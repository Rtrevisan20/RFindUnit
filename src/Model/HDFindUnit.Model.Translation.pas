unit HDFindUnit.Model.Translation;

interface

uses
  HDFindUnit.Model.Interf.Translation;

function CreateTranslation(const LangIndex: Integer): IRFUTranslation;
function Translation: IRFUTranslation;

implementation

uses
  SysUtils;

// One entry per IRFUTranslation method, in the order of the interface.
// Texts with parameters are Format templates (%s / %d).
type
  TRFUText = (
    txName,
    txUnusedUsesIndexing,
    txUnusedUsesAnalyzing,
    txUnusedUsesAllUsed,
    txUnusedUsesUnused,
    txUnusedUsesError,
    txUnusedUsesNotIndexed,
    txOrganizeUsesDone,
    txOrganizeUsesWarning,
    txUnitAddedToInterface,
    txUnitAddedToImplementation,
    txStatusReady,
    txStatusPreparing,
    txStatusProcessing,
    txStatusFilesProcessed,
    txErrorRefreshLibraryPath,
    txErrorRefreshProject,
    txSettingsTitle,
    txSettingsGeneral,
    txSettingsShortcuts,
    txSettingsAutoImport,
    txSettingsUnusedUses,
    txSettingsMoreOptions,
    txSettingsRepoOriginal,
    txSettingsRepoFork,
    txSettingsLanguage,
    txSettingsEnabled,
    txSettingsOpenConfigFile,
    txSettingsAlwaysInterface,
    txSettingsSortByLevel,
    txSettingsSortByLevelHint,
    txSettingsSortAlphabetic,
    txSettingsBreakLine,
    txSettingsBlankLineNamespace,
    txSettingsBlankLineNamespaceHint,
    txSettingsOrganizeAfterInsert,
    txSettingsGroupNonNamespace,
    txSettingsGroupNonNamespaceHint,
    txSettingsDontBreakNonNamespace,
    txSettingsDontBreakNonNamespaceHint,
    txSettingsBreakLineAt,
    txSettingsSortHint,
    txSettingsCreateProjectConfig,
    txSettingsEnableHighlight,
    txSettingsUnderlineMeaning,
    txSettingsImportNotUsed,
    txSettingsDCUNoAccess,
    txSettingsDCPDistributed,
    txSettingsSave,
    txSettingsCancel,
    txSettingsShortcutsDelphi,
    txSettingsNoProjectOpen,
    txSettingsIgnoredUses,
    txSettingsUnusedRules,
    txRemoveUnusedSaveFirst,
    txRemoveUnusedDone,
    txRemoveUnusedConfirm,
    txMenuRemoveUnusedUses,
    txSettingsVerboseLog,
    txSettingsMaxResults,
    txSettingsRememberChoices,
    txSettingsOrganizeUses,
    txFormSearchTitle,
    txFormSearchOptions,
    txFormSearchResult,
    txFormSearchSearch,
    txFormSearchAddTo,
    txFormSearchInterface,
    txFormSearchImplementation,
    txFormSearchAdd,
    txFormSearchSearchHint,
    txFormSearchRefresh,
    txFormSearchSearchLibraryPath,
    txFormSearchSearchProject,
    txFormSearchConfigure,
    txFormSearchTooManyResults,
    txFormSearchTooManyResultsHint,
    txAutoImportNoUnitsToImport,
    txMenuTitle,
    txMenuForceRegister,
    txMenuSearchUnit,
    txMenuOrganizeUses,
    txMenuUnusedUses,
    txMenuImportMissingUnits);

  TRFUTexts = array[TRFUText] of string;

const
  PTBR_TEXTS: TRFUTexts = (
    {Name} 'Português (BR)',
    {UnusedUsesIndexing} 'Indexação do projeto ainda em andamento. Aguarde alguns segundos e tente novamente.',
    {UnusedUsesAnalyzing} 'Analisando units não utilizadas...',
    {UnusedUsesAllUsed} 'Todas as units estão sendo utilizadas.',
    {UnusedUsesUnused} 'Units não utilizadas: %s',
    {UnusedUsesError} 'Erro ao analisar units: %s',
    {UnusedUsesNotIndexed} 'O arquivo atual não pertence ao projeto ou biblioteca indexados. Abra o projeto correto (ou aguarde a indexação terminar) e tente novamente.',
    {OrganizeUsesDone} 'Uses organizadas.',
    {OrganizeUsesWarning} 'Se as Uses contiverem comentários ou IFDEF, não serão organizadas.',
    {UnitAddedToInterface} 'Unit %s adicionada às uses de interface.',
    {UnitAddedToImplementation} 'Unit %s adicionada às uses de implementation.',
    {StatusReady} 'Pronto',
    {StatusPreparing} 'Preparando...',
    {StatusProcessing} '%d/%d Processando...',
    {StatusFilesProcessed} '%d/%d Arquivos processados...',
    {ErrorRefreshLibraryPath} 'Erro ao atualizar Library Path: %s',
    {ErrorRefreshProject} 'Erro ao atualizar projeto: %s',
    {SettingsTitle} 'Configurações',
    {SettingsGeneral} 'Geral',
    {SettingsShortcuts} 'Atalhos',
    {SettingsAutoImport} 'Importação Automática',
    {SettingsUnusedUses} 'Uses não utilizados',
    {SettingsMoreOptions} 'Mais opções',
    {SettingsRepoOriginal} 'Repositório original',
    {SettingsRepoFork} 'Repositório fork',
    {SettingsLanguage} 'Idioma',
    {SettingsEnabled} 'Importar units automaticamente ao compilar com erro',
    {SettingsOpenConfigFile} 'Abrir arquivo de configurações',
    {SettingsAlwaysInterface} 'Sempre importar para a seção de interface',
    {SettingsSortByLevel} 'Classificar uses por nível (RTL > VCL > Third-party)',
    {SettingsSortByLevelHint} 'Classifique por nível: RTL, VCL, Third-party, Projeto',
    {SettingsSortAlphabetic} 'Classificar Uses por ordem alfabética',
    {SettingsBreakLine} 'Quebre a linha a cada nova entrada Uses',
    {SettingsBlankLineNamespace} 'Linha em branco entre namespaces',
    {SettingsBlankLineNamespaceHint} 'Classifique e quebre linha devem estar marcados para usar esta opção',
    {SettingsOrganizeAfterInsert} 'Organize os Uses após inserir uma nova unit no Uses',
    {SettingsGroupNonNamespace} 'Agrupar units sem namespace',
    {SettingsGroupNonNamespaceHint} 'Classifique e quebre linha devem estar marcados para usar esta opção',
    {SettingsDontBreakNonNamespace} 'Não quebre a linha para units sem namespace',
    {SettingsDontBreakNonNamespaceHint} 'Classifique e quebre linha devem estar marcados para usar esta opção',
    {SettingsBreakLineAt} 'Quebra de linha na posição',
    {SettingsSortHint} 'Organização das Uses',
    {SettingsCreateProjectConfig} 'Criar configuração para este projeto',
    {SettingsEnableHighlight} 'Habilitar destaque de units não utilizadas (underline no código)',
    {SettingsUnderlineMeaning} 'Significado das cores do sublinhado:',
    {SettingsImportNotUsed} 'Importação não utilizada',
    {SettingsDCUNoAccess} 'Unit não indexada: só existe o .dcu ou o fonte está fora'
          + #10'do Library/Browsing Path. Não é possível verificar se é usada.',
    {SettingsDCPDistributed} 'Unit distribuída apenas via .dcp da IDE (ex: DockForm, DeskUtil)',
    {SettingsSave} 'Salvar',
    {SettingsCancel} 'Cancelar',
    {SettingsShortcutsDelphi} 'Atalhos (vale após salvar)',
    {SettingsNoProjectOpen} 'Abra (e salve) um projeto para criar a configuração dele.',
    {SettingsIgnoredUses} 'Units ignoradas (nunca marcadas como não utilizadas, separadas por vírgula):',
    {SettingsUnusedRules} 'Regras extras: texto no código = unit considerada usada (uma por linha, ex.: .ToJSONObject=DataSet.Serialize)',
    {RemoveUnusedSaveFirst} 'Salve o arquivo antes de remover as uses não utilizadas (a análise usa o arquivo salvo).',
    {RemoveUnusedDone} '%d unit(s) removida(s) do uses.',
    {RemoveUnusedConfirm} 'Remover estas units não utilizadas do uses?' + sLineBreak + sLineBreak + '%s',
    {MenuRemoveUnusedUses} 'Remover uses não utilizadas',
    {SettingsVerboseLog} 'Log detalhado (diagnóstico)',
    {SettingsMaxResults} 'Máx. de resultados na busca:',
    {SettingsRememberChoices} 'Armazene opções para usar na importação automática (Ctrl + Shift + I)',
    {SettingsOrganizeUses} 'Organizar uses (Ctrl + Shift + U)',
    {FormSearchTitle} 'Pesquisar Units',
    {FormSearchOptions} 'Opções',
    {FormSearchResult} 'Resultado',
    {FormSearchSearch} 'Pesquisar',
    {FormSearchAddTo} 'Adicionar à:',
    {FormSearchInterface} '&Interface',
    {FormSearchImplementation} 'Im&plementation',
    {FormSearchAdd} '&Adicionar',
    {FormSearchSearchHint} 'Digite sua pesquisa...',
    {FormSearchRefresh} '&Atualizar',
    {FormSearchSearchLibraryPath} 'Procurar nas Units do Library Path',
    {FormSearchSearchProject} 'Pesquisar nas Units do Projeto',
    {FormSearchConfigure} 'Configurações',
    {FormSearchTooManyResults} 'Existem muitos resultados em sua pesquisa, não estou mostrando tudo. Digite uma busca maior.',
    {FormSearchTooManyResultsHint} 'Lembre-se que você pode criar buscas incrementais como: "string replace", ou procurar os argumentos separadamente.',
    {AutoImportNoUnitsToImport} 'Não há uses disponíveis para importação.',
    {MenuTitle} 'RFindUnit',
    {MenuForceRegister} 'Forçar registro de atalhos',
    {MenuSearchUnit} 'Procurar Unit',
    {MenuOrganizeUses} 'Organizar Uses',
    {MenuUnusedUses} 'Uses não utilizadas',
    {MenuImportMissingUnits} 'Importar Units Faltantes');

const
  EN_TEXTS: TRFUTexts = (
    {Name} 'English',
    {UnusedUsesIndexing} 'Project indexing still in progress. Please wait a few seconds and try again.',
    {UnusedUsesAnalyzing} 'Analyzing unused units...',
    {UnusedUsesAllUsed} 'All units are being used.',
    {UnusedUsesUnused} 'Unused units: %s',
    {UnusedUsesError} 'Error analyzing units: %s',
    {UnusedUsesNotIndexed} 'The current file is not part of the indexed project or library. Open the correct project (or wait for indexing to finish) and try again.',
    {OrganizeUsesDone} 'Uses organized.',
    {OrganizeUsesWarning} 'If Uses contain comments or IFDEF, they will not be organized.',
    {UnitAddedToInterface} 'Unit %s added to interface uses.',
    {UnitAddedToImplementation} 'Unit %s added to implementation uses.',
    {StatusReady} 'Ready',
    {StatusPreparing} 'Preparing...',
    {StatusProcessing} '%d/%d Processing...',
    {StatusFilesProcessed} '%d/%d Files processed...',
    {ErrorRefreshLibraryPath} 'Error refreshing Library Path: %s',
    {ErrorRefreshProject} 'Error refreshing project: %s',
    {SettingsTitle} 'Settings',
    {SettingsGeneral} 'General',
    {SettingsShortcuts} 'Shortcuts',
    {SettingsAutoImport} 'Auto Import',
    {SettingsUnusedUses} 'Unused Uses',
    {SettingsMoreOptions} 'More options',
    {SettingsRepoOriginal} 'Original repository',
    {SettingsRepoFork} 'Fork repository',
    {SettingsLanguage} 'Language',
    {SettingsEnabled} 'Import units automatically when the build fails',
    {SettingsOpenConfigFile} 'Open configuration file',
    {SettingsAlwaysInterface} 'Always import to interface section',
    {SettingsSortByLevel} 'Sort uses by level (RTL > VCL > Third-party)',
    {SettingsSortByLevelHint} 'Sort by level: RTL, VCL, Third-party, Project',
    {SettingsSortAlphabetic} 'Sort uses alphabetically',
    {SettingsBreakLine} 'Break line at each new Uses entry',
    {SettingsBlankLineNamespace} 'Blank line between namespaces',
    {SettingsBlankLineNamespaceHint} 'Sort and Break line should be checked in order to use this option',
    {SettingsOrganizeAfterInsert} 'Organize Uses after inserting a new unit',
    {SettingsGroupNonNamespace} 'Group units without namespace',
    {SettingsGroupNonNamespaceHint} 'Sort and Break line should be checked in order to use this option',
    {SettingsDontBreakNonNamespace} 'Do not break line for units without namespace',
    {SettingsDontBreakNonNamespaceHint} 'Sort and Break line should be checked in order to use this option',
    {SettingsBreakLineAt} 'Break line at position',
    {SettingsSortHint} 'Uses Organization',
    {SettingsCreateProjectConfig} 'Create configuration for this project',
    {SettingsEnableHighlight} 'Enable unused units highlight (underline in code)',
    {SettingsUnderlineMeaning} 'Underline color meaning:',
    {SettingsImportNotUsed} 'Unused import',
    {SettingsDCUNoAccess} 'Unit not indexed: only the .dcu exists or the source is outside'
          + #10'the Library/Browsing Path. Its use cannot be verified.',
    {SettingsDCPDistributed} 'Unit distributed only via IDE .dcp (e.g.: DockForm, DeskUtil)',
    {SettingsSave} 'Save',
    {SettingsCancel} 'Cancel',
    {SettingsShortcutsDelphi} 'Shortcuts (applied when saved)',
    {SettingsNoProjectOpen} 'Open (and save) a project to create its settings.',
    {SettingsIgnoredUses} 'Ignored units (never reported as unused, comma separated):',
    {SettingsUnusedRules} 'Extra rules: text in the code = unit counted as used (one per line, e.g. .ToJSONObject=DataSet.Serialize)',
    {RemoveUnusedSaveFirst} 'Save the file before removing unused uses (the analysis reads the saved file).',
    {RemoveUnusedDone} '%d unit(s) removed from the uses clause.',
    {RemoveUnusedConfirm} 'Remove these unused units from the uses clause?' + sLineBreak + sLineBreak + '%s',
    {MenuRemoveUnusedUses} 'Remove Unused Uses',
    {SettingsVerboseLog} 'Verbose log (diagnostics)',
    {SettingsMaxResults} 'Max. search results:',
    {SettingsRememberChoices} 'Remember choices for auto import (Ctrl + Shift + I)',
    {SettingsOrganizeUses} 'Organize uses (Ctrl + Shift + U)',
    {FormSearchTitle} 'Find Units',
    {FormSearchOptions} 'Options',
    {FormSearchResult} 'Result',
    {FormSearchSearch} 'Search',
    {FormSearchAddTo} 'Add to:',
    {FormSearchInterface} '&Interface',
    {FormSearchImplementation} 'Im&plementation',
    {FormSearchAdd} '&Add',
    {FormSearchSearchHint} 'Type your search...',
    {FormSearchRefresh} '&Refresh',
    {FormSearchSearchLibraryPath} 'Search Library Path units',
    {FormSearchSearchProject} 'Search Project units',
    {FormSearchConfigure} 'Settings',
    {FormSearchTooManyResults} 'There are too many results, not showing everything. Type a bigger search.',
    {FormSearchTooManyResultsHint} 'Remember you can create incremental searches like: "string replace", or search for arguments separately.',
    {AutoImportNoUnitsToImport} 'No uses available for auto-importation.',
    {MenuTitle} 'RFindUnit',
    {MenuForceRegister} 'Force register shortcuts',
    {MenuSearchUnit} 'Find Unit',
    {MenuOrganizeUses} 'Organize Uses',
    {MenuUnusedUses} 'Unused Uses',
    {MenuImportMissingUnits} 'Import Missing Units');

type
  TTranslation = class(TInterfacedObject, IRFUTranslation)
  private
    FEnglish: Boolean;
    function Text(Key: TRFUText): string;
  public
    constructor Create(English: Boolean);

    function GetName: string;
    function GetUnusedUsesIndexing: string;
    function GetUnusedUsesAnalyzing: string;
    function GetUnusedUsesAllUsed: string;
    function GetUnusedUsesUnused(const Units: string): string;
    function GetUnusedUsesError(const Msg: string): string;
    function GetUnusedUsesNotIndexed: string;
    function GetOrganizeUsesDone: string;
    function GetOrganizeUsesWarning: string;
    function GetUnitAddedToInterface(const UnitName: string): string;
    function GetUnitAddedToImplementation(const UnitName: string): string;
    function GetStatusReady: string;
    function GetStatusPreparing: string;
    function GetStatusProcessing(const Current, Total: Integer): string;
    function GetStatusFilesProcessed(const Current, Total: Integer): string;
    function GetErrorRefreshLibraryPath(const Msg: string): string;
    function GetErrorRefreshProject(const Msg: string): string;
    function GetSettingsTitle: string;
    function GetSettingsGeneral: string;
    function GetSettingsShortcuts: string;
    function GetSettingsAutoImport: string;
    function GetSettingsUnusedUses: string;
    function GetSettingsMoreOptions: string;
    function GetSettingsRepoOriginal: string;
    function GetSettingsRepoFork: string;
    function GetSettingsLanguage: string;
    function GetSettingsEnabled: string;
    function GetSettingsOpenConfigFile: string;
    function GetSettingsAlwaysInterface: string;
    function GetSettingsSortByLevel: string;
    function GetSettingsSortByLevelHint: string;
    function GetSettingsSortAlphabetic: string;
    function GetSettingsBreakLine: string;
    function GetSettingsBlankLineNamespace: string;
    function GetSettingsBlankLineNamespaceHint: string;
    function GetSettingsOrganizeAfterInsert: string;
    function GetSettingsGroupNonNamespace: string;
    function GetSettingsGroupNonNamespaceHint: string;
    function GetSettingsDontBreakNonNamespace: string;
    function GetSettingsDontBreakNonNamespaceHint: string;
    function GetSettingsBreakLineAt: string;
    function GetSettingsSortHint: string;
    function GetSettingsCreateProjectConfig: string;
    function GetSettingsEnableHighlight: string;
    function GetSettingsUnderlineMeaning: string;
    function GetSettingsImportNotUsed: string;
    function GetSettingsDCUNoAccess: string;
    function GetSettingsDCPDistributed: string;
    function GetSettingsSave: string;
    function GetSettingsCancel: string;
    function GetSettingsShortcutsDelphi: string;
    function GetSettingsNoProjectOpen: string;
    function GetSettingsIgnoredUses: string;
    function GetSettingsUnusedRules: string;
    function GetRemoveUnusedSaveFirst: string;
    function GetRemoveUnusedDone(Count: Integer): string;
    function GetRemoveUnusedConfirm(const Units: string): string;
    function GetMenuRemoveUnusedUses: string;
    function GetSettingsVerboseLog: string;
    function GetSettingsMaxResults: string;
    function GetSettingsRememberChoices: string;
    function GetSettingsOrganizeUses: string;
    function GetFormSearchTitle: string;
    function GetFormSearchOptions: string;
    function GetFormSearchResult: string;
    function GetFormSearchSearch: string;
    function GetFormSearchAddTo: string;
    function GetFormSearchInterface: string;
    function GetFormSearchImplementation: string;
    function GetFormSearchAdd: string;
    function GetFormSearchSearchHint: string;
    function GetFormSearchRefresh: string;
    function GetFormSearchSearchLibraryPath: string;
    function GetFormSearchSearchProject: string;
    function GetFormSearchConfigure: string;
    function GetFormSearchTooManyResults: string;
    function GetFormSearchTooManyResultsHint: string;
    function GetAutoImportNoUnitsToImport: string;
    function GetMenuTitle: string;
    function GetMenuForceRegister: string;
    function GetMenuSearchUnit: string;
    function GetMenuOrganizeUses: string;
    function GetMenuUnusedUses: string;
    function GetMenuImportMissingUnits: string;
  end;

var
  FCurrentTranslation: IRFUTranslation;

function CreateTranslation(const LangIndex: Integer): IRFUTranslation;
begin
  // 0 = PT-BR (default), 1 = EN
  Result := TTranslation.Create(LangIndex = 1);
  FCurrentTranslation := Result;
end;

function Translation: IRFUTranslation;
begin
  if FCurrentTranslation = nil then
    FCurrentTranslation := TTranslation.Create(False);
  Result := FCurrentTranslation;
end;

{ TTranslation }

constructor TTranslation.Create(English: Boolean);
begin
  inherited Create;
  FEnglish := English;
end;

function TTranslation.Text(Key: TRFUText): string;
begin
  if FEnglish then
    Result := EN_TEXTS[Key]
  else
    Result := PTBR_TEXTS[Key];
end;

function TTranslation.GetName: string; begin Result := Text(txName); end;
function TTranslation.GetUnusedUsesIndexing: string; begin Result := Text(txUnusedUsesIndexing); end;
function TTranslation.GetUnusedUsesAnalyzing: string; begin Result := Text(txUnusedUsesAnalyzing); end;
function TTranslation.GetUnusedUsesAllUsed: string; begin Result := Text(txUnusedUsesAllUsed); end;
function TTranslation.GetUnusedUsesUnused(const Units: string): string;
begin
  Result := Format(Text(txUnusedUsesUnused), [Units]);
end;

function TTranslation.GetUnusedUsesError(const Msg: string): string;
begin
  Result := Format(Text(txUnusedUsesError), [Msg]);
end;

function TTranslation.GetUnusedUsesNotIndexed: string; begin Result := Text(txUnusedUsesNotIndexed); end;
function TTranslation.GetOrganizeUsesDone: string; begin Result := Text(txOrganizeUsesDone); end;
function TTranslation.GetOrganizeUsesWarning: string; begin Result := Text(txOrganizeUsesWarning); end;
function TTranslation.GetUnitAddedToInterface(const UnitName: string): string;
begin
  Result := Format(Text(txUnitAddedToInterface), [UnitName]);
end;

function TTranslation.GetUnitAddedToImplementation(const UnitName: string): string;
begin
  Result := Format(Text(txUnitAddedToImplementation), [UnitName]);
end;

function TTranslation.GetStatusReady: string; begin Result := Text(txStatusReady); end;
function TTranslation.GetStatusPreparing: string; begin Result := Text(txStatusPreparing); end;
function TTranslation.GetStatusProcessing(const Current, Total: Integer): string;
begin
  Result := Format(Text(txStatusProcessing), [Current, Total]);
end;

function TTranslation.GetStatusFilesProcessed(const Current, Total: Integer): string;
begin
  Result := Format(Text(txStatusFilesProcessed), [Current, Total]);
end;

function TTranslation.GetErrorRefreshLibraryPath(const Msg: string): string;
begin
  Result := Format(Text(txErrorRefreshLibraryPath), [Msg]);
end;

function TTranslation.GetErrorRefreshProject(const Msg: string): string;
begin
  Result := Format(Text(txErrorRefreshProject), [Msg]);
end;

function TTranslation.GetSettingsTitle: string; begin Result := Text(txSettingsTitle); end;
function TTranslation.GetSettingsGeneral: string; begin Result := Text(txSettingsGeneral); end;
function TTranslation.GetSettingsShortcuts: string; begin Result := Text(txSettingsShortcuts); end;
function TTranslation.GetSettingsAutoImport: string; begin Result := Text(txSettingsAutoImport); end;
function TTranslation.GetSettingsUnusedUses: string; begin Result := Text(txSettingsUnusedUses); end;
function TTranslation.GetSettingsMoreOptions: string; begin Result := Text(txSettingsMoreOptions); end;
function TTranslation.GetSettingsRepoOriginal: string; begin Result := Text(txSettingsRepoOriginal); end;
function TTranslation.GetSettingsRepoFork: string; begin Result := Text(txSettingsRepoFork); end;
function TTranslation.GetSettingsLanguage: string; begin Result := Text(txSettingsLanguage); end;
function TTranslation.GetSettingsEnabled: string; begin Result := Text(txSettingsEnabled); end;
function TTranslation.GetSettingsOpenConfigFile: string; begin Result := Text(txSettingsOpenConfigFile); end;
function TTranslation.GetSettingsAlwaysInterface: string; begin Result := Text(txSettingsAlwaysInterface); end;
function TTranslation.GetSettingsSortByLevel: string; begin Result := Text(txSettingsSortByLevel); end;
function TTranslation.GetSettingsSortByLevelHint: string; begin Result := Text(txSettingsSortByLevelHint); end;
function TTranslation.GetSettingsSortAlphabetic: string; begin Result := Text(txSettingsSortAlphabetic); end;
function TTranslation.GetSettingsBreakLine: string; begin Result := Text(txSettingsBreakLine); end;
function TTranslation.GetSettingsBlankLineNamespace: string; begin Result := Text(txSettingsBlankLineNamespace); end;
function TTranslation.GetSettingsBlankLineNamespaceHint: string; begin Result := Text(txSettingsBlankLineNamespaceHint); end;
function TTranslation.GetSettingsOrganizeAfterInsert: string; begin Result := Text(txSettingsOrganizeAfterInsert); end;
function TTranslation.GetSettingsGroupNonNamespace: string; begin Result := Text(txSettingsGroupNonNamespace); end;
function TTranslation.GetSettingsGroupNonNamespaceHint: string; begin Result := Text(txSettingsGroupNonNamespaceHint); end;
function TTranslation.GetSettingsDontBreakNonNamespace: string; begin Result := Text(txSettingsDontBreakNonNamespace); end;
function TTranslation.GetSettingsDontBreakNonNamespaceHint: string; begin Result := Text(txSettingsDontBreakNonNamespaceHint); end;
function TTranslation.GetSettingsBreakLineAt: string; begin Result := Text(txSettingsBreakLineAt); end;
function TTranslation.GetSettingsSortHint: string; begin Result := Text(txSettingsSortHint); end;
function TTranslation.GetSettingsCreateProjectConfig: string; begin Result := Text(txSettingsCreateProjectConfig); end;
function TTranslation.GetSettingsEnableHighlight: string; begin Result := Text(txSettingsEnableHighlight); end;
function TTranslation.GetSettingsUnderlineMeaning: string; begin Result := Text(txSettingsUnderlineMeaning); end;
function TTranslation.GetSettingsImportNotUsed: string; begin Result := Text(txSettingsImportNotUsed); end;
function TTranslation.GetSettingsDCUNoAccess: string; begin Result := Text(txSettingsDCUNoAccess); end;
function TTranslation.GetSettingsDCPDistributed: string; begin Result := Text(txSettingsDCPDistributed); end;
function TTranslation.GetSettingsSave: string; begin Result := Text(txSettingsSave); end;
function TTranslation.GetSettingsCancel: string; begin Result := Text(txSettingsCancel); end;
function TTranslation.GetSettingsShortcutsDelphi: string; begin Result := Text(txSettingsShortcutsDelphi); end;
function TTranslation.GetSettingsNoProjectOpen: string; begin Result := Text(txSettingsNoProjectOpen); end;
function TTranslation.GetSettingsIgnoredUses: string; begin Result := Text(txSettingsIgnoredUses); end;
function TTranslation.GetSettingsUnusedRules: string; begin Result := Text(txSettingsUnusedRules); end;
function TTranslation.GetRemoveUnusedSaveFirst: string; begin Result := Text(txRemoveUnusedSaveFirst); end;
function TTranslation.GetRemoveUnusedDone(Count: Integer): string;
begin
  Result := Format(Text(txRemoveUnusedDone), [Count]);
end;

function TTranslation.GetRemoveUnusedConfirm(const Units: string): string;
begin
  Result := Format(Text(txRemoveUnusedConfirm), [Units]);
end;

function TTranslation.GetMenuRemoveUnusedUses: string; begin Result := Text(txMenuRemoveUnusedUses); end;
function TTranslation.GetSettingsVerboseLog: string; begin Result := Text(txSettingsVerboseLog); end;
function TTranslation.GetSettingsMaxResults: string; begin Result := Text(txSettingsMaxResults); end;
function TTranslation.GetSettingsRememberChoices: string; begin Result := Text(txSettingsRememberChoices); end;
function TTranslation.GetSettingsOrganizeUses: string; begin Result := Text(txSettingsOrganizeUses); end;
function TTranslation.GetFormSearchTitle: string; begin Result := Text(txFormSearchTitle); end;
function TTranslation.GetFormSearchOptions: string; begin Result := Text(txFormSearchOptions); end;
function TTranslation.GetFormSearchResult: string; begin Result := Text(txFormSearchResult); end;
function TTranslation.GetFormSearchSearch: string; begin Result := Text(txFormSearchSearch); end;
function TTranslation.GetFormSearchAddTo: string; begin Result := Text(txFormSearchAddTo); end;
function TTranslation.GetFormSearchInterface: string; begin Result := Text(txFormSearchInterface); end;
function TTranslation.GetFormSearchImplementation: string; begin Result := Text(txFormSearchImplementation); end;
function TTranslation.GetFormSearchAdd: string; begin Result := Text(txFormSearchAdd); end;
function TTranslation.GetFormSearchSearchHint: string; begin Result := Text(txFormSearchSearchHint); end;
function TTranslation.GetFormSearchRefresh: string; begin Result := Text(txFormSearchRefresh); end;
function TTranslation.GetFormSearchSearchLibraryPath: string; begin Result := Text(txFormSearchSearchLibraryPath); end;
function TTranslation.GetFormSearchSearchProject: string; begin Result := Text(txFormSearchSearchProject); end;
function TTranslation.GetFormSearchConfigure: string; begin Result := Text(txFormSearchConfigure); end;
function TTranslation.GetFormSearchTooManyResults: string; begin Result := Text(txFormSearchTooManyResults); end;
function TTranslation.GetFormSearchTooManyResultsHint: string; begin Result := Text(txFormSearchTooManyResultsHint); end;
function TTranslation.GetAutoImportNoUnitsToImport: string; begin Result := Text(txAutoImportNoUnitsToImport); end;
function TTranslation.GetMenuTitle: string; begin Result := Text(txMenuTitle); end;
function TTranslation.GetMenuForceRegister: string; begin Result := Text(txMenuForceRegister); end;
function TTranslation.GetMenuSearchUnit: string; begin Result := Text(txMenuSearchUnit); end;
function TTranslation.GetMenuOrganizeUses: string; begin Result := Text(txMenuOrganizeUses); end;
function TTranslation.GetMenuUnusedUses: string; begin Result := Text(txMenuUnusedUses); end;
function TTranslation.GetMenuImportMissingUnits: string; begin Result := Text(txMenuImportMissingUnits); end;
initialization

finalization
  FCurrentTranslation := nil;

end.
