object frmFindUnit: TfrmFindUnit
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Pesquisar Units'
  ClientHeight = 501
  ClientWidth = 598
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  Visible = True
  StyleName = 'Windows'
  OnClose = FormClose
  OnCreate = FormCreate
  OnShow = FormShow
  TextHeight = 13
  object btn1: TSpeedButton
    Left = 287
    Top = 252
    Width = 23
    Height = 22
  end
  object grpOptions: TGroupBox
    Left = 0
    Top = 409
    Width = 598
    Height = 92
    Align = alBottom
    Caption = 'Op'#231#245'es'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    TabOrder = 2
    DesignSize = (
      598
      92)
    object lblProjectUnitsStatus: TLabel
      Left = 226
      Top = 26
      Width = 70
      Height = 13
      Caption = 'Carregando...'
    end
    object lblLibraryUnitsStatus: TLabel
      Left = 226
      Top = 57
      Width = 70
      Height = 13
      Caption = 'Carregando...'
    end
    object btnRefreshProject: TSpeedButton
      Left = 220
      Top = 21
      Width = 64
      Height = 22
      Cursor = crHandPoint
      Caption = '&Atualizar'
      Visible = False
      OnClick = btnRefreshProjectClick
    end
    object btnRefreshLibraryPath: TSpeedButton
      Left = 220
      Top = 52
      Width = 64
      Height = 22
      Cursor = crHandPoint
      Caption = 'At&ualizar'
      OnClick = btnRefreshLibraryPathClick
    end
    object chkSearchLibraryPath: TCheckBox
      Left = 19
      Top = 51
      Width = 190
      Height = 24
      Caption = 'Procurar nas Units do Library Path'
      Checked = True
      State = cbChecked
      TabOrder = 1
      WordWrap = True
      OnClick = chkSearchLibraryPathClick
    end
    object chkSearchProjectFiles: TCheckBox
      Left = 19
      Top = 24
      Width = 166
      Height = 17
      Caption = 'Pesquisar nas Units do Projeto'
      Checked = True
      State = cbChecked
      TabOrder = 0
      OnClick = chkSearchProjectFilesClick
    end
  end
  object grpResult: TGroupBox
    Left = 0
    Top = 73
    Width = 598
    Height = 336
    Align = alClient
    Caption = 'Resultado'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    TabOrder = 1
    object lstResult: TListBox
      AlignWithMargins = True
      Left = 5
      Top = 18
      Width = 588
      Height = 266
      Align = alClient
      ItemHeight = 13
      TabOrder = 0
      OnClick = lstResultClick
      OnDblClick = lstResultDblClick
    end
    object pnlMsg: TPanel
      Left = 2
      Top = 287
      Width = 594
      Height = 47
      Align = alBottom
      TabOrder = 1
      Visible = False
      object lblMessage: TLabel
        Left = 1
        Top = 1
        Width = 568
        Height = 13
        Align = alClient
        Caption = 
          'Lembre-se que voc'#234' pode criar pesquisas incrementais como: "stri' +
          'ng replace", ou procurar os argumentos separadamente.'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = 19174
        Font.Height = -11
        Font.Name = 'Segoe UI'
        Font.Style = [fsItalic]
        ParentFont = False
        Layout = tlCenter
        WordWrap = True
      end
    end
  end
  object grpSearch: TGroupBox
    Left = 0
    Top = 0
    Width = 598
    Height = 73
    Align = alTop
    Caption = 'Pesquisar'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    TabOrder = 0
    DesignSize = (
      598
      73)
    object lblWhere: TLabel
      Left = 16
      Top = 51
      Width = 61
      Height = 13
      Caption = 'Adicionar '#224':'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
    end
    object edtSearch: TEdit
      Left = 16
      Top = 21
      Width = 478
      Height = 21
      TabOrder = 0
      Text = 'Digite sua pesquisa...'
      OnChange = edtSearchChange
      OnClick = edtSearchClick
      OnKeyDown = edtSearchKeyDown
    end
    object rbInterface: TRadioButton
      Left = 84
      Top = 49
      Width = 113
      Height = 17
      Caption = '&Interface'
      Checked = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 2
      TabStop = True
    end
    object rbImplementation: TRadioButton
      Left = 203
      Top = 49
      Width = 113
      Height = 17
      Caption = 'Im&plementation'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 3
    end
    object btnAdd: TButton
      Left = 500
      Top = 19
      Width = 85
      Height = 25
      Anchors = [akTop, akRight]
      Caption = '&Adicionar'
      TabOrder = 1
      OnClick = btnAddClick
    end
  end
  object aevKeys: TApplicationEvents
    OnMessage = aevKeysMessage
    Left = 506
    Top = 124
  end
  object tmrLoadedItens: TTimer
    Interval = 100
    OnTimer = tmrLoadedItensTimer
    Left = 498
    Top = 189
  end
end
