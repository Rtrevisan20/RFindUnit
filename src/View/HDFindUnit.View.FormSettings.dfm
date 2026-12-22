object frmSettings: TfrmSettings
  Left = 0
  Top = 0
  BorderStyle = bsSizeToolWin
  Caption = 'Configura'#231#245'es'
  ClientHeight = 478
  ClientWidth = 691
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  Position = poOwnerFormCenter
  OnClose = FormClose
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 13
  object pgcMain: TPageControl
    Left = 0
    Top = 0
    Width = 691
    Height = 437
    ActivePage = tsGeneral
    Align = alClient
    TabOrder = 0
    StyleName = 'Windows'
    OnChange = pgcMainChange
    object tsGeneral: TTabSheet
      Caption = 'Geral'
      ImageIndex = 1
      object grpGeneralSettings: TGroupBox
        Left = 0
        Top = 0
        Width = 683
        Height = 409
        Align = alClient
        Caption = 'Configura'#231#245'es'
        TabOrder = 0
        ExplicitTop = -2
        object lblLinkRepoOriginal: TLabel
          Left = 15
          Top = 391
          Width = 181
          Height = 13
          Cursor = crHandPoint
          Caption = 'https://github.com/rfrezino/RFindUnit'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlue
          Font.Height = -11
          Font.Name = 'Tahoma'
          Font.Style = [fsItalic, fsUnderline]
          ParentFont = False
          OnClick = lblLinkRepoOriginalClick
        end
        object Label1: TLabel
          Left = 15
          Top = 376
          Width = 91
          Height = 13
          Caption = 'Reposit'#243'rio original'
        end
        object Label10: TLabel
          Left = 318
          Top = 376
          Width = 76
          Height = 13
          Caption = 'Reposit'#243'rio fork'
        end
        object lblLinkRepoFork: TLabel
          Left = 318
          Top = 391
          Width = 202
          Height = 13
          Cursor = crHandPoint
          Caption = 'https://github.com/Rtrevisan20/RFindUnit'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlue
          Font.Height = -11
          Font.Name = 'Tahoma'
          Font.Style = [fsItalic, fsUnderline]
          ParentFont = False
          OnClick = lblLinkRepoOriginalClick
        end
        object grpShotCuts: TGroupBox
          Left = 15
          Top = 20
          Width = 297
          Height = 77
          Caption = 'Atalhos'
          TabOrder = 0
          object chkMemorize: TCheckBox
            Left = 12
            Top = 13
            Width = 274
            Height = 28
            Caption = 
              'Armazene op'#231#245'es para usar na importa'#231#227'o autom'#225'tica (Ctrl + Shift' +
              ' + I)'
            Checked = True
            State = cbChecked
            TabOrder = 0
            WordWrap = True
          end
          object chkOrganizeUses: TCheckBox
            Left = 12
            Top = 46
            Width = 194
            Height = 17
            Caption = 'Organizar uses (Ctrl + Shift + U)'
            TabOrder = 1
          end
        end
        object grpUsesOrganization: TGroupBox
          Left = 15
          Top = 108
          Width = 297
          Height = 261
          Caption = 'Organiza'#231#227'o das Uses'
          TabOrder = 1
          object lblBreakLineAt: TLabel
            Left = 15
            Top = 199
            Width = 130
            Height = 13
            Caption = 'Quebra de linha na posi'#231#227'o'
          end
          object chkAlwaysImportToInterfaceSection: TCheckBox
            Left = 15
            Top = 42
            Width = 229
            Height = 17
            Caption = 'Sempre importar para a se'#231#227'o de interface'
            TabOrder = 1
          end
          object chkSortAfterAdding: TCheckBox
            Left = 15
            Top = 64
            Width = 210
            Height = 17
            Caption = 'Classificar Uses por ordem alfab'#233'tica'
            TabOrder = 2
            OnClick = chkSortAfterAddingClick
          end
          object chkBreakline: TCheckBox
            Left = 15
            Top = 104
            Width = 210
            Height = 17
            Caption = 'Quebre a linha a cada nova entrada Uses'
            TabOrder = 3
            OnClick = chkBreaklineClick
          end
          object chkBlankLineBtwNamespace: TCheckBox
            Left = 32
            Top = 126
            Width = 193
            Height = 17
            Hint = 
              'Classifique e quebre linha devem estar marcados para usar esta o' +
              'p'#231#227'o'
            Caption = 'Linha em branco entre namespaces'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 4
          end
          object chbOrganizeUsesAfterInsertingNewUsesUnit: TCheckBox
            Left = 15
            Top = 21
            Width = 279
            Height = 17
            Caption = 'Organize os Uses ap'#243's inserir uma nova unit no Uses'
            TabOrder = 0
          end
          object medtBreakUsesLineAtPosition: TMaskEdit
            Left = 155
            Top = 196
            Width = 34
            Height = 21
            EditMask = '!9!9!9;1; '
            MaxLength = 3
            TabOrder = 7
            Text = '120'
          end
          object chbGroupNonNameSpaceUnits: TCheckBox
            Left = 32
            Top = 148
            Width = 193
            Height = 17
            Hint = 
              'Classifique e quebre linha devem estar marcados para usar esta o' +
              'p'#231#227'o'
            Caption = 'Agrupar units sem namespace'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 5
          end
          object chbDontBreakLineForNonNameSpaceUnits: TCheckBox
            Left = 32
            Top = 171
            Width = 249
            Height = 17
            Hint = 
              'Classifique e quebre linha devem estar marcados para usar esta o' +
              'p'#231#227'o'
            Caption = 'N'#227'o quebre a linha para units sem namespace'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 6
          end
          object chkSortUsesByLevel: TCheckBox
            Left = 15
            Top = 84
            Width = 274
            Height = 17
            Hint = 'Classifique por n'#237'vel: RTL, VCL, Third-party, Projeto'
            Caption = 'Classificar uses por n'#237'vel (RTL > VCL > Third-party)'
            ParentShowHint = False
            ShowHint = True
            TabOrder = 8
          end
        end
        object GroupBox1: TGroupBox
          Left = 318
          Top = 20
          Width = 350
          Height = 169
          Caption = 'Uses n'#227'o utilizadas'
          TabOrder = 2
          object Label2: TLabel
            Left = 45
            Top = 64
            Width = 118
            Height = 13
            Caption = 'Importa'#231#227'o n'#227'o utilizada'
          end
          object Label3: TLabel
            Left = 11
            Top = 41
            Width = 173
            Height = 13
            Caption = 'Significado das cores do sublinhado:'
          end
          object shpUnused: TShape
            Left = 11
            Top = 62
            Width = 23
            Height = 17
            Brush.Color = 33023
          end
          object Shape2: TShape
            Left = 11
            Top = 92
            Width = 23
            Height = 17
            Brush.Color = clSilver
          end
          object Label4: TLabel
            Left = 45
            Top = 87
            Width = 297
            Height = 26
            Caption = 
              'Unit n'#227'o indexada: s'#243' existe o .dcu ou o fonte est'#225' fora'#10'do Libr' +
              'ary/Browsing Path. N'#227'o '#233' poss'#237'vel verificar se '#233' usada.'
          end
          object Label5: TLabel
            Left = 45
            Top = 118
            Width = 265
            Height = 26
            Caption = 'Unit distribu'#237'da apenas via .dcp da IDE (ex: DockForm, DeskUtil)'
            WordWrap = True
          end
          object Shape3: TShape
            Left = 11
            Top = 123
            Width = 23
            Height = 17
            Brush.Color = 10086911
          end
          object chbEnableHighlight: TCheckBox
            Left = 11
            Top = 18
            Width = 331
            Height = 17
            Caption = 'Habilitar destaque de units n'#227'o utilizadas (underline no c'#243'digo)'
            TabOrder = 0
          end
        end
        object GroupBox2: TGroupBox
          Left = 318
          Top = 192
          Width = 350
          Height = 177
          Caption = 'Mais op'#231#245'es'
          TabOrder = 3
          object lblLanguage: TLabel
            Left = 7
            Top = 11
            Width = 36
            Height = 13
            Caption = 'Idioma:'
          end
          object lblMaxResults: TLabel
            Left = 162
            Top = 11
            Width = 96
            Height = 13
            Caption = 'Max. de resultados:'
          end
          object chkVerboseLog: TCheckBox
            Left = 7
            Top = 54
            Width = 329
            Height = 17
            Caption = 'Log detalhado'
            TabOrder = 0
          end
          object cbbLanguage: TComboBox
            Left = 7
            Top = 27
            Width = 145
            Height = 21
            Style = csDropDownList
            TabOrder = 1
            OnChange = cbbLanguageChange
          end
          object edtMaxResults: TEdit
            Left = 162
            Top = 27
            Width = 95
            Height = 21
            NumbersOnly = True
            TabOrder = 2
          end
          object btnCreateProjectConfiguration: TButton
            Left = 141
            Top = 149
            Width = 206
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
        683
        409)
      object grdAutoImport: TStringGrid
        Left = 0
        Top = 48
        Width = 683
        Height = 328
        Anchors = [akLeft, akTop, akRight, akBottom]
        ColCount = 2
        DefaultColWidth = 300
        FixedCols = 0
        RowCount = 2
        Options = [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRangeSelect, goColSizing, goEditing, goTabs]
        TabOrder = 1
      end
      object grpAutoSettings: TGroupBox
        Left = 0
        Top = 0
        Width = 683
        Height = 48
        Align = alTop
        Caption = 'Configura'#231#245'es'
        TabOrder = 0
        object chkAutoEnabled: TCheckBox
          Left = 16
          Top = 18
          Width = 440
          Height = 21
          Caption = 'Habilitado'
          TabOrder = 1
        end
        object btn1: TButton
          Left = 480
          Top = 14
          Width = 157
          Height = 25
          Caption = 'Abrir arquivo de configura'#231#245'es'
          TabOrder = 0
          OnClick = btn1Click
        end
      end
      object btnAddAutoImport: TButton
        Left = 8
        Top = 382
        Width = 80
        Height = 25
        Anchors = [akLeft, akBottom]
        Caption = 'Adicionar'
        TabOrder = 2
        OnClick = btnAddAutoImportClick
      end
      object btnDeleteAutoImport: TButton
        Left = 94
        Top = 382
        Width = 80
        Height = 25
        Anchors = [akLeft, akBottom]
        Caption = 'Excluir'
        TabOrder = 3
        OnClick = btnDeleteAutoImportClick
      end
    end
    object tsUnusedUses: TTabSheet
      Caption = 'Uses n'#227'o utilizados'
      ImageIndex = 2
      DesignSize = (
        683
        409)
      object lblUnusedRules: TLabel
        Left = 4
        Top = 4
        Width = 68
        Height = 13
        Caption = 'Regras extras'
      end
      object lblIgnoredUses: TLabel
        Left = 4
        Top = 168
        Width = 74
        Height = 13
        Caption = 'Units ignoradas'
      end
      object mmoUnusedRules: TMemo
        Left = 0
        Top = 20
        Width = 683
        Height = 140
        Anchors = [akLeft, akTop, akRight]
        ScrollBars = ssBoth
        TabOrder = 1
      end
      object mmoIgnoreUses: TMemo
        Left = 0
        Top = 186
        Width = 683
        Height = 223
        Align = alBottom
        Lines.Strings = (
          'mmoIgnoreUses')
        ScrollBars = ssHorizontal
        TabOrder = 0
      end
    end
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 437
    Width = 691
    Height = 41
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 1
    DesignSize = (
      691
      41)
    object btnSave: TButton
      Left = 512
      Top = 8
      Width = 80
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Salvar'
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TButton
      Left = 600
      Top = 8
      Width = 80
      Height = 25
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Cancelar'
      ModalResult = 2
      TabOrder = 1
    end
  end
end
