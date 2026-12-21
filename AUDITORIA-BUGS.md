# Auditoria HDFindUnit — Funcionalidades e Bugs (2026-12-20)

Leitura completa de `src/` (Model, View, Controller, Utils). Exceção: `Translation.pas`, que só contém strings.
Legenda de IDE: **[D]** Delphi · **[L]** Lazarus · **[D/L]** os dois.
Severidade: 🔴 crítico (corrompe código, crash, recurso morto) · 🟠 alto · 🟡 médio · ⚪ baixo/limpeza.

---

## 1. Mapa de funcionalidades

| # | Funcionalidade | Entrada | Fluxo principal | IDE |
|---|---|---|---|---|
| F1 | **Find Unit** | Ctrl+Shift+A | `OpenForm`/`OpenFindUnit` → `ForceLoadProjectPath` → `TfrmFindUnit` → `GetProjectUnits`/`GetLibraryPathUnits` (`TSearchString.GetMatch`) → `TResultImportanceCalculator` → `TSourceFileEditor.AddUsesToInterface/Implementation` | D/L |
| F2 | **Organize Uses** | Ctrl+Shift+U | `TEnvironmentController.OrganizeUses` → `TFileRegion.OrganizeUses` (`RemoveAllSection` + `AddUsesInternal(TStringList)`) com ordenação alfabética, por nível ou por namespace | D/L |
| F3 | **Unused Uses (mensagem)** | Ctrl+Shift+L (D) / Ctrl+Shift+N (L) | `TUnsedUsesProcessor.Process` (AST + fallback por scan do fonte + índice de element names + heurísticas implícitas) | D/L |
| F4 | **Unused Uses (pintura no gutter)** | automático | `TRfIDENotifier` → `TRfEditorNotifier` → `TRfPaintUnsuedUses` (TTask + SVG) | D |
| F5 | **Auto Import** | Ctrl+Shift+I e Ctrl+Space | `TAutoImport.LoadUnitListToImport` (erros "Undeclared identifier" + memória INI) → `AddUnit` | D (L: menu existe, função vazia) |
| F6 | **Memória de escolhas** | ao adicionar unit | `TAutoImport.SetMemorizedUnit` (INI `MEMORIZEDUNIT`) | D/L |
| F7 | **Import descomentando** | dentro da F1 | `FindCommentedUses` + `UncommentLine` | D/L |
| F8 | **Indexação** | lazy ou na carga | `TParserWorker` (lista os `.pas`/`.pp`, cache por data, `TPasFileParser`) → `TUnits` → `BuildElementIndex` | D (thread) / L (síncrona) |
| F9 | **Dependências Boss** | indexação do projeto | `GetProjectSearchPathsFromDproj` | D (L: stub vazio) |
| F10 | **Descompilação de DCU** | botão no FormSearch | `TDcuDecompiler` (dcu32int.exe) | D |
| F11 | **Configurações** | botão / Ctrl+Shift+K (L) | `TfrmSettings` + `TSettings` (INI) | D/L |
| F12 | **Notificações** | todas as ações | `TfrmMessage.ShowInfoToUser` | D/L |
| F13 | **i18n PT-BR/EN** | Configurações | `Translation()` / `CreateTranslation` | D/L |
| F14 | **Guarda de escopo de projeto** | F3/F4 | `IsFileIndexed`, `ProjectClosing` | D (L: parcial) |

---

## 2. Bugs

### 🔴 Críticos

| ID | IDE | Onde | Bug | Cenário |
|---|---|---|---|---|
| B01 | D/L | `FileEditor.pas:773` `RemoveAllSection` | `DeleteInformationFrom(StartLine - 1, …)` apaga **sempre** a linha anterior ao `uses`, partindo do princípio de que ela está em branco | `interface` e `uses` em linhas seguidas, sem linha em branco: Ctrl+Shift+U (ou add com sort) **apaga a palavra `interface`/`implementation`**. O mesmo vale para um comentário logo acima do `uses`. A reinserção usa `RegionPosition` desatualizada |
| B02 | L | `Controller.Lazarus.pas:184` | `EnvControl: IRFUEnvironmentController := FEnvControl` sobre um `TInterfacedObject` com refcount 0: ao sair do método o refcount volta a 0 e o **controller é liberado**. `FEnvControl` fica apontando para memória liberada | 1º Ctrl+Shift+N funciona, e o próximo comando dá AV ou corrompe memória. `UnusedUses.SetEnvControl` também guarda a interface |
| B03 | D/L | `FileEditor.pas:184-187` `GetPositionOfString` | Ignora **qualquer linha que termina com espaço** (`Line[Length(Line)] = ' '`) | `uses ` ou `interface ` com espaço no fim (comum) não é encontrado: a unit é inserida num lugar errado ou cria-se um `uses` duplicado |
| B04 | D/L | `FileEditor.pas:164-204` | Busca de `interface`/`implementation`/`uses` por palavra, **sem ignorar comentários e strings** | Um cabeçalho como `{ implementation of X }` ou `// uses ...` faz a região apontar para o comentário. Se não existe `uses` na implementation, a palavra `uses` num comentário mais abaixo vira o bloco, e as linhas até o próximo `;` são reescritas |
| B05 | D/L | `FileEditor.pas:159-222` | `.dpr`/`.lpr`/`.dpk` (sem `interface`): `StartLine = -1` → `FFileContent[-1]` → exceção engolida pelo `Prepare`. Depois `AddUsesInternal` escreve na linha 0 | Find Unit em arquivo de programa insere `uses` no topo do arquivo ou dá AV |
| B06 | D/L | `Utils.pas:475` `RemoveDelphiComments` | Corta **o resto da linha** no primeiro `{`/`(*` | `SysUtils, {Classes,} Math,` → `Math` some de `FUses`: depois vem duplicado no add ou é perdido no organize. Comentários multilinha também não são tratados |
| B07 | D/L | `FileEditor.pas:884` `FindCommentedUses` | Casamento por **substring** e comentário de fim de linha tratado como "unit comentada" | Adicionar `Forms` com `{ Vcl.Forms }` descomenta `Vcl.Forms`. Adicionar `SysUtils` com `Classes, // usa SysUtils` vira código lixo: `Classes, usa SysUtils,` |
| B08 | D | `DcuDecompiler.pas:101-110` | Lógica invertida: apaga **toda linha não vazia** | Todo `.pas` descompilado que passa pelo Fix fica vazio |
| B09 | D | `DcuDecompiler.pas:163` + `Utils/Worker` | `ShellExecute` assíncrono (1 processo por DCU, sem esperar) e `FixeGeneratedFiles` roda antes de os arquivos existirem. Além disso, `FindUnitDcuDir` **nunca é adicionado** aos paths indexados | Milhares de processos simultâneos e um resultado que nunca é indexado: o recurso inteiro está morto |
| B10 | L | `OTAUtils.pas:374` `GetLibraryPath` (FPC) | Indexa **só `lcl`**. A RTL/FCL/packages do FPC não entram | `TStringList`, `FreeAndNil`, `TDictionary`… não aparecem no Ctrl+Shift+A do Lazarus. E `lcl/interfaces/*` de todos os widgetsets entra recursivamente |

### 🟠 Altos

| ID | IDE | Onde | Bug | Cenário |
|---|---|---|---|---|
| B11 | D/L | `FileEditor.pas:402-416` `AddUses` | `Result` só vira `True` no caminho do "descomentar" | `TSourceFileEditor.AddUnit` (Auto Import) **nunca mostra** "unit adicionada" |
| B12 | D/L | `FileEditor.pas:430` | Regex `\bUSES[^<.>]` rejeita qualquer unit que **comece com "Uses"** (ex.: `UsesHelper`) e mesmo assim retorna `True` | A unit não é adicionada, mas a mensagem diz que foi |
| B13 | D/L | `FileEditor.pas:817-834` `RemoveUsesFromList` | Regex sem escape (`.` do namespace), sensível a maiúsculas/minúsculas, remove também em comentários. O `TRegExpr` vaza (nunca é liberado) | Mover a unit entre interface e implementation pode falhar em silêncio ou cortar `Vcl.Forms` → `Vcl` |
| B14 | D/L | `FileEditor.pas:206-221` | O record `TCharPosition` não é inicializado. Sem `;`, `EndLine/EndPos` ficam com lixo | Organize ou remove apaga um intervalo arbitrário de linhas |
| B15 | D/L | `FileCache.pas:300` `TUnits.Destroy` | Não libera `FUnitsPath`/`FUniqueUnitNames`. `SetUnits`/`ProjectClosing` (`Units := nil`) não liberam o `TUnits` antigo nem os `TPasFile` | Vazamento de memória a cada recarga (library ~280k entradas) |
| B16 | D | `EnvironmentController.pas` + `FileCache.pas` | `OnFinished*` grava `Units` numa thread de fundo enquanto a UI lê `GetFindInfo`/`PasExists` **sem lock** (`SetUnits` sem `FRc`) | AV intermitente buscando durante um reload |
| B17 | D | `IncluderHandlerInc.pas:127` | `FIncList.AddOrSetValue` é chamado por várias threads do `TParallel.For` sem lock | Dicionário corrompido ou crash durante a indexação paralela |
| B18 | D/L | `EnvironmentController.pas:448` `LoadLibraryPath` | Guarda `not Ready → Exit`. Se a carga falhar (exceção, 30s de timeout, `GetDataAsString` de chave ausente), `Ready` nunca volta | Library fica em "processando" **para sempre** até reiniciar a IDE |
| B19 | D | `EnvironmentController.pas:268` `Destroy` | Threads de indexação continuam rodando depois do `Free` dos controllers. Os workers nunca são liberados | AV ao fechar a IDE ou desinstalar o pacote |
| B20 | D | `Main.pas:117-125, 384` | `UnregisterAboutBox` testa `AboutBoxIndex = 0` (deveria ser `<> 0`). `Clear` (`RemoveKeyboardBinding`) **nunca é chamado** | Recompilar/reinstalar o pacote deixa binding e about box órfãos: AV ao apertar o atalho |
| B21 | D | `Main.pas:285-302`, `UnusedUses.pas:783` | `ForceRunDependencies`/`GetCurrentProject` (OTA) chamados de uma thread `TTask` | OTA não é thread-safe: travamento ou AV esporádico |
| B22 | D/L | `UnusedUses.pas:796-817` | Arquivo inexistente, falha de parse (`FUnitNode = nil`) ou timeout de dependências saem em silêncio | A mensagem diz **"Todas as units estão sendo utilizadas"** quando, na verdade, nada foi analisado |
| B23 | D | `PaintUnusedUses.pas:333-362` | A task captura `Self` sem referência. Exceção deixa `FProcessed = uspRunning` para sempre e vaza `UnusedUnit` | Fechar o arquivo durante a análise dá AV. Um erro deixa a ampulheta eterna |
| B24 | D | `PaintUnusedUses.pas:229-243` | Arquivo fora do escopo (`FNotIndexed`) fica `uspComplete` com lista vazia e mostra o **check verde**. Units `uetNoPasFile`/`uetDcp` contam como unused e mostram o **ícone de warning** | O ícone contradiz a mensagem |
| B25 | D | `FormSearch.pas:279` `aevKeysMessage` | `TApplicationEvents.OnMessage` é global e o form é não-modal: **todo WM_KEYDOWN da IDE** é redirecionado para `edtSearch` | Com o Find Unit aberto, digitar no editor manda as teclas para a busca |
| B26 | L | `FormSearch.pas:243-277` | `KeyPreview` zera ↑/↓ e Ctrl+A em qualquer controle | Não dá para navegar na lista de resultados com as setas |
| B27 | L | `Controller.Lazarus.pas:239-248` | Com seleção, `Line := -1` | Com texto selecionado na implementation, a unit vai sempre para a interface |
| B28 | L | `Settings.pas` + `AutoImport.pas` | Os dois abrem **o mesmo INI** (`memoryconfig.ini`). O `TIniFile` do FPC faz cache do arquivo inteiro, e o `UpdateFile` do AutoImport regrava a cópia antiga | Mudar uma configuração e depois adicionar uma unit com "lembrar escolha" **reverte as configurações** |
| B29 | D/L | `ResultsImportanceCalculator.pas:115-118` | O modo Levenshtein retorna a **distância** (menor é melhor), mas `Process` escolhe o **maior** valor | Com o algoritmo alternativo, o item pré-selecionado é o pior resultado |

### 🟡 Médios

| ID | IDE | Onde | Bug |
|---|---|---|---|
| B30 | D/L | `FileEditor.pas:512` | `'SYNCObjs'` comparado com texto em MAIÚSCULAS nunca casa: SyncObjs vai para o nível "projeto". A lista de nível 0 não tem as units do FPC/LCL (Windows, Forms, Controls…), o que deixa a ordenação por nível ruim no Lazarus |
| B31 | D/L | `FileEditor.pas:539` | `CompareStr` (sensível a maiúsculas/minúsculas) no sort por nível/namespace, contra `Sort` (insensível) no alfabético: ordem inconsistente |
| B32 | D/L | `FileEditor.pas:653-671` | `AreThereUnparsableCharsInSection` não detecta `(* *)`: o organize **apaga** esses comentários (e diretivas `(*$IFDEF*)`) |
| B33 | D/L | `FileEditor.pas:709` | `GetUsesFromText` troca espaço por vírgula: `X in 'path\x.pas'` (dpr/dpk) vira lixo |
| B34 | D | `OTAUtils.pas:654` `EditorAsString` | O buffer UTF-8 é lido em blocos de 1024 e convertido como Ansi: acentos quebram (inclusive um caractere multibyte cortado entre blocos), e as colunas do `GetWordAtCursor` deslocam |
| B35 | D/L | `UnusedUses.pas:149-163` | `FormInfraPrefixes` inclui `VCL.` e `WINAPI.`: num form VCL, **nenhuma** unit `Vcl.*`/`Winapi.*` sem uso é reportada |
| B36 | L | `UnusedUses.pas:653` | `PasExists(Nome + '.pas')`: units `.pp` são tratadas como não indexadas. Sem `BDS`, tudo vira `uetDcp` |
| B37 | D/L | `UnusedUses.pas:343-354` | `Result.Add` com nomes repetidos em "Ignorar uses" dá exceção de duplicata e a análise aborta |
| B38 | D/L | `UnusedUses.pas:372-374` | `Exit` por `vSystemRunning` vaza `AllPossibleMatches` |
| B39 | D | `DelphiVlcWrapper.pas:66-86` | O handle do editor fica em cache para sempre (`FFound := True` mesmo sem achar). No fallback, `Result.Bottom` não é inicializado. `Integer(@Caption)` trunca o ponteiro na IDE 64-bit |
| B40 | D/L | `FormMessage.pas` | Mensagens multilinha/longas (lista de unused, "muitos resultados") são medidas e desenhadas como uma linha só: a janela passa da tela |
| B41 | D/L | `ImageRepository.pas:133-173` | Uma flag `FSVGDarkTheme` compartilhada pelos 3 SVGs: depois de trocar o tema, só o primeiro SVG pedido é recriado |
| B42 | D/L | `ResultsImportanceCalculator.pas:101-111` | `GetCurClass` ignora o parâmetro: `MatchesFullName` é sempre verdadeiro e o bônus de pontuação não tem efeito |
| B43 | D/L | `PasParser.pas:508-563` | Exceção em qualquer etapa descarta a unit inteira (`Result := nil`) e vaza `FResultItem`. `GetConstants` dá AV se `ntName = nil` |
| B44 | D/L | `Utils.pas:453` `ConvertPathsToFullPath` | `$(` sem `)` gera **loop infinito**. `$(Platform)`/`$(Config)` não são variáveis de ambiente e são trocados por vazio |
| B45 | D/L | `FormSettings.pas:158, 303` | `StrToInt` do campo "quebrar linha em" dentro do `FormDestroy`: valor inválido dá exceção no destrutor. Não existe cancelar (sempre salva) |
| B46 | D/L | `Settings.pas:101-104` | A posição do form é `Cardinal`: monitor à esquerda (X negativo) vira um valor enorme e o form abre fora da tela |
| B47 | D/L | `FormSearch.pas:629-636` | Sem editor ativo (designer focado), `FFileEditor` recebe `nil` e o add dá AV |
| B48 | L | `EnvironmentController.pas:465-472` | A indexação síncrona no thread da UI **congela o Lazarus** no 1º Ctrl+Shift+A (o FPC suporta subclasse de `TThread`, não precisa de closure) |

### ⚪ Baixos / código morto / divergências

| ID | Onde | Item |
|---|---|---|
| B49 | `CompilerInterceptor.pas` | Todos os métodos estão vazios. O throttling descrito no AGENTS (#73) não existe mais. Candidato a remoção |
| B50 | `Settings.EnableExperimentalFindUnusedUses` | O setting nunca é consultado — ✅ removido (a pintura já é controlada por "Habilitar destaque") |
| B51 | `FormSettings.btnCreateProjectConfiguration` | Só mostra o nome do projeto (sobra de debug). No Delphi dá AV sem projeto aberto |
| B52 | `EnvironmentController.GetLibraryPathStatus` | O worker nunca é liberado, então o status nunca volta para "Pronto" |
| B53 | `SearchString.GetMatch` | `Result.Text := Result.Text + …` é quadrático (performance) |
| B54 | `AutoImport` | Depende do texto em inglês "Undeclared identifier": não funciona em IDE localizada. No Lazarus o menu existe, mas a função é vazia |
| B55 | `FormSearch.lstResultDblClick` | `Close` duplicado (o `AddUnit` já fecha) |
| B56 | `PaintUnusedUses` | Regex sem escape e sem âncora de linha: pinta o nome em comentários ou como substring (`Forms` em `Vcl.Forms`). `HourGlass` PNG por instância nunca é liberado |
| B57 | `OTAUtils.GetDefaultBrowser` | O handle do `FileCreate` nunca é fechado |
| B58 | `Utils.IsProcessRunning` | O snapshot vaza se der exceção |

---

## 3. Status das correções

| Grupo | Bugs | Status |
|---|---|---|
| 1 — Corrupção de código | B01, B03, B04, B05, B06, B07, B11, B12, B13, B14 (+ `FUses` acumulando entre `Prepare`) | ✅ Corrigido em 2026-12-20 (`FileEditor.pas`, `Utils.pas`). Compila em Delphi e Lazarus. **Falta testar na IDE** |
| 2 — Crashes | B02, B16, B17, B19, B20, B21, B23, B47 | ✅ Corrigido em 2026-12-20. Compila em Delphi e Lazarus. **Falta testar na IDE** (principalmente fechar a IDE e reinstalar o pacote) |
| 3 — Recursos quebrados | B10, B18, B22, B24, B25, B26, B27, B28, B29 | ✅ Corrigido em 2026-12-20. Compila em Delphi e Lazarus. **Falta testar na IDE** |
| 4 — DCU | B08, B09 | ✅ Recurso **removido** em 2026-12-20: o dcu32int 1.20 falha em DCUs do Delphi 12 (ex.: `Data.DB`), a saída não é Pascal válido para o DelphiAST, e só 189 de 1874 DCUs não têm fonte (quase todos TeeChart). No lugar, `$(BDS)\source` é indexado com subpastas |
| 5 — Vazamentos/performance | B15, B48, B53 (+ unit grudada no 1º resultado da busca) | ✅ Corrigido em 2026-12-20. Compila em Delphi e Lazarus. **Falta testar na IDE** |
| 6 — Médios/baixos | B30, B31, B34–B46, B51, B52, B55–B58 (B32/B33 já resolvidos no grupo 1) | ✅ Corrigido em 2026-12-20. Compila em Delphi e Lazarus. **Falta testar na IDE** |
| 6 — Auto Import | B49, B54 | ✅ Implementado em 2026-12-20: import automático após build com falha (Delphi: `AfterCompile`; Lazarus: `OnProjectBuildingFinished`), detecção independente do idioma (Delphi: identificador entre aspas no Error Insight; Lazarus: mensagem FPC 5000), só importa identificadores memorizados. **Falta testar na IDE** |
| 6 — Pendentes de decisão | ~~B50~~ ✅ removido, ~~B45~~ ✅ botões Salvar/Cancelar (só Salvar grava) | ✅ Corrigido em 2026-12-21 |

## 4. Ordem sugerida de correção

1. **Corrupção de código:** B01, B03, B04, B06, B07, B14, B05, B13, B12, B11
2. **Crashes:** B02, B16, B17, B19, B20, B23, B47, B21
3. **Recursos quebrados:** B10, B18, B22, B28, B29, B24, B25, B26, B27
4. **DCU:** B08 e B09 (corrigir ou remover o recurso)
5. **Vazamentos/performance:** B15, B48, B53
6. **Médios e baixos**
