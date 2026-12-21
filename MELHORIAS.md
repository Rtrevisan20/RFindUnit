# Melhorias propostas — RFindUnit / HDFindUnit

Análise de 2026-12-21, feita depois da auditoria de bugs (`AUDITORIA-BUGS.md`, 58/58 corrigidos).
Aqui não há defeitos: são oportunidades de deixar o plugin mais útil, mais rápido e mais fácil de manter.

Legenda: **D** = Delphi, **L** = Lazarus. Impacto e esforço: Alto / Médio / Baixo.

## 1. Funcionalidades

| # | IDE | Melhoria | Motivo | Impacto | Esforço |
|---|---|---|---|---|---|
| M01 | L | Indexar os search paths do projeto e dos pacotes | `GetProjectSearchPathsFromDproj` não faz nada no FPC (`OTAUtils.pas:315`). As pastas "Other unit files" do `.lpi` e as units dos pacotes instalados (BGRABitmap, Indy, Synapse…) não aparecem no Ctrl+Shift+A. Fonte: `LazarusIDE.ActiveProject.LazCompilerOptions.OtherUnitFiles` e `PackageEditingInterface` | Alto | Médio |
| M02 | D/L | Cache do índice em disco | O índice fica só na memória. A cada abertura da IDE, todo o `$(BDS)\source` (~282 mil elementos) é parseado de novo. Gravar os `TUnits` por arquivo, junto com a data de modificação, e reparsear só o que mudou deixa o índice pronto em segundos | Alto | Alto |
| M03 | D/L | Ação "Remover uses não utilizadas" | Hoje o plugin só lista e pinta. Remover as `uetUnused` (nunca as cinzas e amarelas), com confirmação, usando o mesmo caminho do Organize | Alto | Médio |
| M04 | D/L | Heurísticas do Unused Uses configuráveis | Regras fixas no código: FireDAC `*Def`, `DataSet.Serialize`, `FireDAC.Stan.Param` e `FormInfraPrefixes` (`UnusedUses.pas:158, 925-952`). Passar para regras no INI ("se aparecer X, a unit Y conta como usada"), editáveis na aba Unused Uses | Médio | Médio |
| M05 | D/L | Configuração por projeto | O botão `btnCreateProjectConfiguration` existe, mas está invisível. Permitir lista de ignorados e opções do Organize por projeto (arquivo ao lado do `.dproj`/`.lpi`) | Médio | Médio |
| M06 | D/L | Ranking que aprende | Pôr no topo do Ctrl+Shift+A as units escolhidas com frequência (a memória do `StoreChoices` já existe) e manter um histórico das últimas buscas | Médio | Baixo |
| M07 | D/L | Limite de resultados configurável | `MAX_RETURN_ITEMS = 200` é fixo (`Header.pas:34`) | Baixo | Baixo |

## 2. Experiência de uso

| # | IDE | Melhoria | Motivo | Impacto | Esforço |
|---|---|---|---|---|---|
| M08 | D/L | Opção "Log detalhado" nas Configurações | `Logger.Debug` só grava com o depurador ligado no Delphi. Isso atrapalhou o diagnóstico da ampulheta e do Auto Import. Uma opção no INI liberaria os logs Debug sob demanda | Médio | Baixo |
| M09 | D/L | Suporte a HiDPI | Os forms não tratam escala (issue #75 do upstream continua aberta): em 150% textos e controles ficam cortados. Revisar `Scaled`/anchors e testar em 125%, 150% e 200% | Médio | Médio |
| M10 | D | Atalhos configuráveis no Delphi | No Delphi os atalhos são fixos no código; no Lazarus dá para remapear em Key Mappings. A aba Atalhos poderia permitir editar | Médio | Médio |

## 3. Distribuição e documentação

| # | IDE | Melhoria | Motivo | Impacto | Esforço |
|---|---|---|---|---|---|
| M11 | L | README com o Lazarus | O README não cita o Lazarus nenhuma vez. Faltam instalação do `.lpk`, atalhos do Lazarus (N e K) e diferenças entre as IDEs | Alto | Baixo |
| M12 | D | Atualizar o instalador e o Delphinus | O instalador conhece até o Delphi 12 e procura pastas `Packages\DelphiBerlin\`, `DelphiAthens\`… que não existem (só há `DelphiTokyo`). `Delphinus.Install.json` aponta para Seattle/Berlin. O `Installer.exe` está versionado no git | Alto | Médio |
| M13 | D | Organizar a pasta de pacotes | `Packages/DelphiTokyo` gera `RFindUnit290` (Delphi 12). Renomear para `Packages/Delphi` (ou por versão) e preparar o Delphi 13 | Baixo | Baixo |
| M14 | L | Instalador ou guia para o Lazarus | Hoje instalar exige abrir o `.lpk` manualmente. Um passo a passo (ou script com `lazbuild --add-package`) ajuda | Médio | Baixo |

## 4. Qualidade do código

| # | IDE | Melhoria | Motivo | Impacto | Esforço |
|---|---|---|---|---|---|
| M15 | D/L | Reativar os testes | `Test/RFindUnitTests.dpr` referencia `..\Interfaces\Interf.EnvironmentController.pas`, da estrutura antiga ao MVC: o projeto não compila. Reativar e cobrir principalmente o `FileEditor` (Organize/Add uses, onde estavam os bugs que corrompiam código), `PasParser` e `SearchString`. No Lazarus, um runner `fpcunit` | Alto | Médio |
| M16 | L | CI no GitHub Actions | Compilar o `.lpk` com `lazbuild` a cada push garante que nenhuma mudança quebre o lado Lazarus (o Delphi não roda em CI grátis, mas o FPC sim) | Médio | Médio |
| M17 | D/L | Traduções em tabela | `Translation.pas` tem 1.034 linhas: cada texto é um método abstrato mais dois overrides. Uma tabela indexada por chave (ou `resourcestring`) corta ~70% e facilita um terceiro idioma | Médio | Médio |
| M18 | D/L | Trocar esperas com `Sleep` por eventos | Cinco loops de espera (`EnvironmentController.pas:261, 354, 679`, `Main.pas:402`, `UnusedUses.pas:809`). Um `TEvent` sinalizado ao fim da indexação evita espera ativa e travadas curtas | Baixo | Médio |
| M19 | D/L | Dividir as units grandes | `FileEditor.pas` (1.139 linhas) e `UnusedUses.pas` (1.019): separar heurísticas, parsing de uses e escrita no editor facilita manutenção e testes | Baixo | Médio |
| M20 | L | Tirar caminhos fixos | Fallback `C:\lazarus\lcl` em `OTAUtils.pas:422`. Usar a macro `$(LazarusDir)` via `IDEMacros` | Baixo | Baixo |

## 5. Ordem sugerida

1. **M11** — README com o Lazarus (rápido e quem instala sente na hora)
2. **M15** — testes funcionando (protege tudo que vem depois)
3. **M01** — search paths no Lazarus (maior lacuna funcional do port)
4. **M03** — remover uses não utilizadas (recurso mais pedido nesse tipo de plugin)
5. **M08** — log detalhado (barato e acelera diagnósticos)
6. **M02** — cache em disco (maior ganho de performance, mas o mais trabalhoso)
7. Demais conforme interesse: M12/M14 (distribuição), M04/M05 (configuração), M09 (DPI), M16-M20 (manutenção)
