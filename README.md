# RFindUnit - Fork do RFindUnit Original

> **Fork do projeto [RFindUnit](https://github.com/rfrezino/RFindUnit) de Rodrigo Farias Rezino**, com correções de bugs, novas funcionalidades e reestruturação do código.

O RFindUnit é um plugin para as IDEs **Delphi** e **Lazarus** que substitui a funcionalidade nativa "Find Unit" (Ctrl+Shift+A), conhecida por ser lenta e instável. O mesmo código-fonte compila nas duas IDEs (`{$IFDEF FPC}` onde há diferença).

**Repositório original:** https://github.com/rfrezino/RFindUnit

**Fork ativo:** https://github.com/Rtrevisan20/RFindUnit

---

## Funcionalidades

| Função | Delphi | Lazarus | Descrição |
| --- | --- | --- | --- |
| Find Unit | **Ctrl+Shift+A** | **Ctrl+Shift+A** | Busca inteligente de units para importação |
| Organize Uses | **Ctrl+Shift+U** | **Ctrl+Shift+U** | Ordena e organiza a cláusula uses |
| Unused Uses | **Ctrl+Shift+L** | **Ctrl+Shift+N** | Detecta units não utilizadas no código |
| Remover uses não utilizadas | menu | menu | Remove (com confirmação) as units laranja do uses |
| Importar Units Faltantes | **Ctrl+Shift+I** | **Ctrl+Shift+I** | Importa as units dos identificadores não encontrados |
| Configurações | menu | **Ctrl+Shift+K** | Abre as configurações do plugin |
| Auto Import | ao compilar | ao compilar | Importa units automaticamente quando o build falha (configurável) |

Todos os comandos também ficam no menu **Tools → RFindUnit**. No Delphi os atalhos podem ser trocados em **Configurações → Atalhos** (aplicados ao salvar); no Lazarus, em *Tools → Options → Editor → Key Mappings* (categoria "RFindUnit"). No Lazarus o Unused Uses usa **N** porque Ctrl+Shift+L já é "Local Variables" da IDE.

### Find Unit (Ctrl+Shift+A)

Busca inteligente de units com suporte a namespaces fully qualified e ResourceString. Encontra as Units instaladas com o gerenciador de dependências o [Boss](https://github.com/HashLoad/boss).

- **Ranking que aprende:** com "Lembrar escolhas" ligado, as units que você mais escolhe sobem no resultado (desempate entre itens com a mesma correspondência)
- **Item selecionado:** o resultado que vem selecionado é o de nome mais parecido com a busca; entre nomes parciais, ganha o elemento de nome mais curto (sem contar o nome da unit)
- **Limite de resultados configurável:** *Configurações → Max. de resultados na busca* (20 a 5000, padrão 200)
- **Lazarus:** além da LCL/FPC, indexa as pastas "Other unit files" do projeto e as pastas dos pacotes requeridos (BGRABitmap, Indy, Synapse...)
- **Índice em cache no disco:** ao reabrir a IDE, a library vem do cache e só as units alteradas são lidas de novo (ver [Desempenho](#desempenho))

![Find Unit](https://github.com/Rtrevisan20/RFindUnit/blob/master/Resources/RFindUnitImage.png)

### Organize Uses (Ctrl+Shift+U)

Ordena e organiza a cláusula uses com várias opções:

- Ordenação alfabética (padrão)
- Ordenação por nível (RTL → VCL → FMX → Third-party → Project)
- Agrupamento por namespace
- Quebra de linha configurável
- Preserva comentários no bloco uses
- Em DataModules, o uses da implementation fica sempre **abaixo** do `{%CLASSGROUP '...'}` (exigido pela IDE; componentes como o FastReport falham se a diretiva não vier logo após `implementation`). Rodar o Ctrl+Shift+U corrige arquivos que já estejam com o uses acima da diretiva

![Organize Uses](https://github.com/Rtrevisan20/RFindUnit/blob/master/Resources/organizeAfter.png)

### Unused Uses (Ctrl+Shift+L no Delphi, Ctrl+Shift+N no Lazarus)

Detecta e destaca units que estão no bloco uses mas não são utilizadas no código.

A detecção usa um índice de element names em memória (lookup O(1)) e o resultado é pintado no editor com código de cores:

| Cor | Significado |
|---|---|
| Laranja | Unit indexada e não utilizada no código |
| Cinza | Unit não indexada mas com `.dcu`/`.pas` no disco (ex: `ToolsAPI`, RTL/VCL fora do índice) |
| Amarelo | Unit distribuída apenas via `.dcp` da IDE (ex: `DockForm`, `DeskUtil`) |

Além do código do `.pas`, a análise lê o `.dfm`/`.fmx`/`.lfm` do form (texto ou binário): ligações com outros forms que só existem ali, como `StyleBook = ViewMain.Style` ou `DataSource = DM.Query`, contam como uso da unit do outro form.

- **Regras extras:** em *Configurações → Uses não utilizados → Regras extras*, uma regra por linha no formato `texto=Unit`: se o texto aparece no código (fora de comentários e strings), a unit conta como usada. Útil para units usadas só por registro ou inicialização
- **Configuração por projeto:** o botão *Criar configuração para este projeto* cria `<projeto>.rfindunit.ini` ao lado do `.dproj`/`.lpi`; as units ignoradas e as regras extras desse arquivo se somam às globais

O check no gutter (unit sem uses não utilizadas) é renderizado com **SVG** (componente [SVG-Ekot](https://github.com/ekot1/DelphiSVG)), com cor que acompanha o tema da IDE (claro/escuro) automaticamente.

![Unused Uses](https://github.com/Rtrevisan20/RFindUnit/blob/master/Resources/CheckedAndNotOk.png)

### Auto Import

Quando um build falha com "identificador não encontrado", o plugin procura no índice qual unit declara o identificador e a adiciona ao uses. Se apenas uma unit declara o identificador, ela é importada e memorizada; se houver mais de uma, nada é feito (use o Ctrl+Shift+A para escolher). Habilite em *Configurações → Importação Automática*. As escolhas memorizadas ficam separadas por IDE (no Delphi `System.DateUtils`, no Lazarus `DateUtils`).

### Internacionalização (i18n)

Suporte a múltiplos idiomas (PT-BR / EN) com tradução dinâmica de todas as mensagens da interface.

### Log detalhado

O log fica em `%APPDATA%\DelphiFindUnit\Logger\`. Para diagnóstico, ligue *Configurações → Log detalhado*: as mensagens de depuração passam a ser gravadas também fora do depurador.

---

## Bugs Corrigidos (neste fork)

| Bug                                 | Severidade  | Descrição                                                                         |
| ----------------------------------- | ----------- | --------------------------------------------------------------------------------- |
| #76                                 | **Crítica** | Organize Uses destruía a cláusula uses (race condition + posições desatualizadas) |
| #73                                 | **Alta**    | Consumo excessivo de CPU (re-parse frequente + threads desnecessárias)            |
| #80                                 | Média       | Não encontrava ResourceString/Constants no parser                                 |
| #72                                 | Média       | Namespaces não eram fully qualified na busca                                      |
| Ctrl+Shift+L sem resultado          | **Alta**    | LoadProjectPath nunca era chamado na inicialização                                |
| Ctrl+Shift+L só analisava interface | Média       | Bloco implementation era ignorado no Unused Uses                                  |
| Ctrl+Shift+U corrompia classes      | **Alta**    | Posições stale inseria tokens dentro de declarações de classe                     |
| Ctrl+Shift+U linhas em branco       | Média       | Removia/adicionava linhas em branco incorretamente                                |
| Import com comments                 | Média       | Units comentadas no uses não eram importadas/descomentadas                        |
| Acentuação PT-BR                    | Baixa       | Strings com caracteres corrompidos (encoding sem BOM)                             |
| Uses acima do `{%CLASSGROUP}`       | **Alta**    | Em DataModules o uses da implementation era inserido acima da diretiva, quebrando componentes (FastReport) |
| Referências entre forms             | Média       | Unit usada só no `.dfm`/`.fmx` (ex: `StyleBook = ViewMain.Style`) era marcada como não utilizada |
| Vazamento na busca                  | Média       | O cache de busca criava um objeto de trava novo a cada tecla no Ctrl+Shift+A (o cache, que nunca era usado, foi removido) |

---

## Desempenho

O **Unused Uses (Ctrl+Shift+L)** foi otimizado com um índice de elementos em memória, reduzindo drasticamente o tempo de análise:

| Fase | Tempo por unit |
|---|---|
| Antes das otimizações | ~14.000 ms (pior caso) |
| Após as otimizações | **1–58 ms** (média ~13 ms) |

**Melhoria de ~1.000x** no pior caso.

### Otimizações aplicadas

- **Índice de element names em memória** — lookup O(1), substituindo a varredura de todas as units indexadas por palavra buscada
- **Cache do índice em disco** — a library é gravada em `%APPDATA%\DelphiFindUnit\IndexCache\` (um arquivo por IDE). Ao reabrir a IDE o índice carrega em ~0,3 s (2164 units do `$(BDS)\source`) e só os arquivos com data alterada são parseados de novo; o cache só é regravado quando algo mudou
- **Busca sem cópias** — no Ctrl+Shift+A as entradas do índice são comparadas sem criar strings (antes cada uma era copiada e convertida para maiúsculas a cada tecla): cerca de 30% mais rápido em 280 mil entradas
- **Cache de parsing** — arquivos não modificados não são re-parseados (threshold de 1s)
- **Fallback pattern-based** — tipos, variáveis e valores de enum que o parser não extrai são detectados por varredura do código real (comentários/strings ignorados)
- **Detecção de dependências implícitas** — drivers FireDAC (ex: `FireDAC.Phys.PG` via `*Def`), infraestrutura de forms (FMX/FireDAC/Data.Bind por namespace), helpers
- **Guard de escopo de projeto** — arquivos fora do projeto/biblioteca indexados não geram falsos "unused"
- **Pintura em 3 cores** — units não indexadas são distinguidas (cinza/amarelo) das realmente não utilizadas (laranja)
- **Ícones SVG no gutter** — check e ampulheta renderizados via SVG-Ekot, com cor adaptada ao tema da IDE

### Métricas atuais (97 units analisadas)

| Métrica | Valor |
|---|---|
| Média por unit | 12,9 ms |
| Mediana | 9 ms |
| Min / Max | 1 ms / 58 ms |

---

## Estrutura do Projeto

O projeto segue arquitetura **MVC** com prefixo **HD** nas units:

```
src/
  Model/          - Lógica de negócio (22 units)
  View/           - Interface do usuário (4 units + dfm/lfm)
  Controller/     - Controle e orquestração (Delphi: ToolsAPI; Lazarus: IDEIntf)
  Utils/          - Funções auxiliares (1 unit)
```

---

## Instalação

Baixe o [repositório](https://github.com/Rtrevisan20/RFindUnit/archive/master.zip) ou clone:

```
git clone https://github.com/Rtrevisan20/RFindUnit.git
```

### Delphi

**Requisito:** Delphi 10.1 Berlin ou superior (testado no Delphi 12.3)

1. Abra `Packages/Delphi/RFindUnit.dproj` no Delphi
2. Clique com o botão direito no projeto → **Install**

Ou use o instalador: compile `Installer/Installer.dproj`, feche o Delphi e execute o `Installer.exe`. Ele compila o pacote com o `msbuild` da versão escolhida (10.1 Berlin até 13 Florence), copia o BPL para `%PUBLIC%\Documents\RAD Studio\RFindUnit\<versão>\bpl` e o registra em *Known Packages*.

### Lazarus

**Requisito:** Lazarus 3.x ou superior com FPC 3.2.2 (testado no Lazarus 4.x, Windows)

1. *Package → Open Package File (.lpk)* → `Packages/Lazarus/HDFindUnit.Lazarus.lpk`
2. **Compile** e depois **Use → Install**
3. Confirme a reconstrução da IDE

Ou pelo script, com a IDE fechada (compila o pacote, registra e reconstrói a IDE):

```
Installer\install-lazarus.cmd C:\lazarus
```

O primeiro parâmetro é a pasta do Lazarus (padrão `C:\lazarus`); para uma configuração secundária, acrescente `--pcp=C:\pasta\da\config`.

As configurações ficam em `%APPDATA%\DelphiFindUnit\memoryconfig.ini`, compartilhado pelas duas IDEs.

---

## Projetos Referenciados

- [DelphiAST](https://github.com/RomanYankovsky/DelphiAST) — Parser de código Delphi
- [Log4Pascal](https://github.com/martinusso/log4pascal) — Sistema de logging
- [SVG-Ekot](https://github.com/ekot1/DelphiSVG) — Renderização de ícones SVG (compila no Delphi e no FPC)

---

## Contato

**Fork mantido por:** Rtrevisan20
**Autor original:** Rodrigo Farias Rezino — rodrigofrezino@gmail.com

---


## Testes

- Delphi: `Test\run-tests-delphi.cmd` (DUnit)
- Lazarus/FPC: `Test\run-tests-fpc.cmd` (fpcunit)

O CI (GitHub Actions) compila o pacote do Lazarus e roda os testes FPC a cada push.

## Licença

MIT License — Veja o arquivo [LICENSE](LICENSE) para detalhes.
