object frmSettings: TfrmSettings
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Configura'#231#245'es'
  ClientHeight = 545
  ClientWidth = 736
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  OnClose = FormClose
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 13
  object pgcMain: TPageControl
    Left = 0
    Top = 0
    Width = 736
    Height = 504
    ActivePage = tsGeneral
    Align = alClient
    TabOrder = 0
    OnChange = pgcMainChange
    object tsGeneral: TTabSheet
      Caption = 'Geral'
      ImageIndex = 1
      object grpGeneralSettings: TGroupBox
        Left = 0
        Top = 0
        Width = 728
        Height = 476
        Align = alClient
        Caption = 'Configura'#231#245'es'
        TabOrder = 0
        object lblLinkRepoOriginal: TLabel
          Left = 8
          Top = 457
          Width = 197
          Height = 13
          Cursor = crHandPoint
          Caption = 'https://github.com/rfrezino/RFindUnit'
          OnClick = lblLinkRepoOriginalClick
        end
        object Label1: TLabel
          Left = 8
          Top = 440
          Width = 103
          Height = 13
          Caption = 'Reposit'#243'rio original'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          ParentFont = False
        end
        object Label10: TLabel
          Left = 350
          Top = 440
          Width = 84
          Height = 13
          Caption = 'Reposit'#243'rio fork'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          ParentFont = False
        end
        object lblLinkRepoFork: TLabel
          Left = 350
          Top = 457
          Width = 216
          Height = 13
          Cursor = crHandPoint
          Caption = 'https://github.com/Rtrevisan20/RFindUnit'
          OnClick = lblLinkRepoOriginalClick
        end
        object grpShotCuts: TGroupBox
          Left = 8
          Top = 20
          Width = 336
          Height = 98
          Caption = 'Atalhos'
          TabOrder = 0
          object chkMemorize: TCheckBox
            Left = 12
            Top = 20
            Width = 309
            Height = 28
            Caption = 
              'Armazene op'#231#245'es para usar na importa'#231#227'o autom'#225'tica (Ctrl + Shift' +
              ' + I)'
            Checked = True
            Font.Charset = DEFAULT_CHARSET
            Font.Color = clWindowText
            Font.Height = -11
            Font.Name = 'Segoe UI'
            Font.Style = []
            ParentFont = False
            State = cbChecked
            TabOrder = 0
            WordWrap = True
          end
          object chkOrganizeUses: TCheckBox
            Left = 12
            Top = 53
            Width = 309
            Height = 17
            Caption = 'Organizar uses (Ctrl + Shift + U)'
            TabOrder = 1
          end
        end
        object grpUsesOrganization: TGroupBox
          Left = 8
          Top = 122
          Width = 336
          Height = 310
          Caption = 'Organiza'#231#227'o das Uses'
          TabOrder = 1
          object lblBreakLineAt: TLabel
            Left = 8
            Top = 276
            Width = 142
            Height = 13
            Caption = 'Quebra de linha na posi'#231#227'o'
            WordWrap = True
          end
          object chkAlwaysImportToInterfaceSection: TCheckBox
            Left = 8
            Top = 50
            Width = 320
            Height = 30
            Caption = 'Sempre importar para a se'#231#227'o de interface'
            TabOrder = 1
            WordWrap = True
          end
          object chkSortAfterAdding: TCheckBox
            Left = 8
            Top = 80
            Width = 320
            Height = 30
            Caption = 'Classificar Uses por ordem alfab'#233'tica'
            TabOrder = 2
            WordWrap = True
            OnClick = chkSortAfterAddingClick
          end
          object chkBreakline: TCheckBox
            Left = 8
            Top = 140
            Width = 320
            Height = 30
            Caption = 'Quebre a linha a cada nova entrada Uses'
            TabOrder = 3
            WordWrap = True
            OnClick = chkBreaklineClick
          end
          object chkBlankLineBtwNamespace: TCheckBox
            Left = 18
            Top = 174
            Width = 300
            Height = 20
            Hint = 
              'Classifique e quebre linha devem estar marcados para usar esta o' +
              'p'#231#227'o'
            Caption = 'Linha em branco entre namespaces'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 4
            WordWrap = True
          end
          object chbOrganizeUsesAfterInsertingNewUsesUnit: TCheckBox
            Left = 8
            Top = 20
            Width = 320
            Height = 30
            Caption = 'Organize os Uses ap'#243's inserir uma nova unit no Uses'
            TabOrder = 0
            WordWrap = True
          end
          object medtBreakUsesLineAtPosition: TMaskEdit
            Left = 188
            Top = 276
            Width = 34
            Height = 21
            EditMask = '!9!9!9;1; '
            MaxLength = 3
            TabOrder = 7
            Text = '120'
          end
          object chbGroupNonNameSpaceUnits: TCheckBox
            Left = 18
            Top = 198
            Width = 300
            Height = 20
            Hint = 
              'Classifique e quebre linha devem estar marcados para usar esta o' +
              'p'#231#227'o'
            Caption = 'Agrupar units sem namespace'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 5
            WordWrap = True
          end
          object chbDontBreakLineForNonNameSpaceUnits: TCheckBox
            Left = 18
            Top = 223
            Width = 300
            Height = 20
            Hint = 
              'Classifique e quebre linha devem estar marcados para usar esta o' +
              'p'#231#227'o'
            Caption = 'N'#227'o quebre a linha para units sem namespace'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 6
            WordWrap = True
          end
          object chkSortUsesByLevel: TCheckBox
            Left = 8
            Top = 110
            Width = 320
            Height = 30
            Hint = 'Classifique por n'#237'vel: RTL, VCL, Third-party, Projeto'
            Caption = 'Classificar uses por n'#237'vel (RTL > VCL > Third-party)'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 8
            WordWrap = True
          end
        end
        object GroupBox1: TGroupBox
          Left = 350
          Top = 20
          Width = 371
          Height = 212
          Caption = 'Uses n'#227'o utilizadas'
          TabOrder = 2
          object Label2: TLabel
            Left = 40
            Top = 77
            Width = 128
            Height = 13
            Caption = 'Importa'#231#227'o n'#227'o utilizada'
          end
          object Label3: TLabel
            Left = 11
            Top = 54
            Width = 191
            Height = 13
            Caption = 'Significado das cores do sublinhado:'
          end
          object shpUnused: TShape
            Left = 11
            Top = 77
            Width = 23
            Height = 17
            Brush.Color = 33023
          end
          object Shape2: TShape
            Left = 11
            Top = 118
            Width = 23
            Height = 17
            Brush.Color = clSilver
          end
          object Label4: TLabel
            Left = 40
            Top = 111
            Width = 313
            Height = 26
            Caption = 
              'Unit n'#227'o indexada: s'#243' existe o .dcu ou o fonte est'#225' fora'#10'do Libr' +
              'ary/Browsing Path. N'#227'o '#233' poss'#237'vel verificar se '#233' usada.'
            WordWrap = True
          end
          object Label5: TLabel
            Left = 40
            Top = 150
            Width = 280
            Height = 26
            Caption = 'Unit distribu'#237'da apenas via .dcp da IDE (ex: DockForm, DeskUtil)'
            WordWrap = True
          end
          object Shape3: TShape
            Left = 11
            Top = 157
            Width = 23
            Height = 17
            Brush.Color = 10086911
          end
          object chbEnableHighlight: TCheckBox
            Left = 11
            Top = 18
            Width = 342
            Height = 30
            Caption = 'Habilitar destaque de units n'#227'o utilizadas (underline no c'#243'digo)'
            TabOrder = 0
            WordWrap = True
          end
        end
        object GroupBox2: TGroupBox
          Left = 351
          Top = 234
          Width = 371
          Height = 198
          Caption = 'Mais op'#231#245'es'
          TabOrder = 3
          object lblLanguage: TLabel
            Left = 7
            Top = 21
            Width = 38
            Height = 13
            Caption = 'Idioma:'
          end
          object lblMaxResults: TLabel
            Left = 202
            Top = 21
            Width = 100
            Height = 13
            Caption = 'Max. de resultados:'
          end
          object chkVerboseLog: TCheckBox
            Left = 7
            Top = 72
            Width = 329
            Height = 30
            Caption = 'Log detalhado'
            TabOrder = 0
          end
          object cbbLanguage: TComboBox
            Left = 7
            Top = 39
            Width = 170
            Height = 21
            Style = csDropDownList
            TabOrder = 1
            OnChange = cbbLanguageChange
          end
          object edtMaxResults: TEdit
            Left = 202
            Top = 39
            Width = 100
            Height = 21
            NumbersOnly = True
            TabOrder = 2
          end
          object btnCreateProjectConfiguration: TButton
            Left = 136
            Top = 165
            Width = 219
            Height = 25
            Caption = 'Criar configura'#231#227'o para o projeto atual'
            TabOrder = 3
            OnClick = btnCreateProjectConfigurationClick
          end
        end
      end
    end
    object tsAutoImport: TTabSheet
      Caption = 'Importa'#231#227'o Autom'#225'tica'
      DesignSize = (
        728
        476)
      object grdAutoImport: TStringGrid
        Left = 0
        Top = 53
        Width = 728
        Height = 385
        Anchors = [akLeft, akTop, akRight, akBottom]
        ColCount = 2
        DefaultColWidth = 300
        FixedCols = 0
        RowCount = 2
        Options = [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRangeSelect, goColSizing, goEditing, goTabs]
        TabOrder = 1
        ColWidths = (
          354
          352)
      end
      object grpAutoSettings: TGroupBox
        Left = 0
        Top = 0
        Width = 728
        Height = 51
        Align = alTop
        Caption = 'Configura'#231#245'es'
        TabOrder = 0
        object chkAutoEnabled: TCheckBox
          Left = 15
          Top = 22
          Width = 440
          Height = 21
          Caption = 'Habilitado'
          TabOrder = 1
        end
        object btn1: TButton
          Left = 472
          Top = 20
          Width = 189
          Height = 25
          Caption = 'Abrir arquivo de configura'#231#245'es'
          TabOrder = 0
          OnClick = btn1Click
        end
      end
      object btnAddAutoImport: TButton
        Left = 8
        Top = 449
        Width = 80
        Height = 25
        Anchors = [akLeft, akBottom]
        Caption = 'Adicionar'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Segoe UI'
        Font.Style = []
        ParentFont = False
        TabOrder = 2
        OnClick = btnAddAutoImportClick
      end
      object btnDeleteAutoImport: TButton
        Left = 94
        Top = 449
        Width = 80
        Height = 25
        Anchors = [akLeft, akBottom]
        Caption = 'Excluir'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Segoe UI'
        Font.Style = []
        ParentFont = False
        TabOrder = 3
        OnClick = btnDeleteAutoImportClick
      end
    end
    object tsUnusedUses: TTabSheet
      Caption = 'Uses n'#227'o utilizados'
      ImageIndex = 2
      DesignSize = (
        728
        476)
      object lblUnusedRules: TLabel
        Left = 0
        Top = 4
        Width = 68
        Height = 13
        Caption = 'Regras extras'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Segoe UI'
        Font.Style = []
        ParentFont = False
      end
      object lblIgnoredUses: TLabel
        Left = 0
        Top = 173
        Width = 82
        Height = 13
        Caption = 'Units ignoradas'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Segoe UI'
        Font.Style = []
        ParentFont = False
      end
      object mmoUnusedRules: TMemo
        Left = 0
        Top = 20
        Width = 728
        Height = 140
        Anchors = [akLeft, akTop, akRight]
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Segoe UI'
        Font.Style = []
        ParentFont = False
        ScrollBars = ssBoth
        TabOrder = 1
      end
      object mmoIgnoreUses: TMemo
        Left = 0
        Top = 192
        Width = 728
        Height = 284
        Align = alBottom
        Lines.Strings = (
          'mmoIgnoreUses')
        ScrollBars = ssBoth
        TabOrder = 0
      end
    end
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 504
    Width = 736
    Height = 41
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 1
    DesignSize = (
      736
      41)
    object btnSave: TButton
      Left = 557
      Top = 8
      Width = 80
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Salvar'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Segoe UI'
      Font.Style = []
      ModalResult = 1
      ParentFont = False
      TabOrder = 0
    end
    object btnCancel: TButton
      Left = 645
      Top = 8
      Width = 80
      Height = 25
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Cancelar'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Segoe UI'
      Font.Style = []
      ModalResult = 2
      ParentFont = False
      TabOrder = 1
    end
  end
end
