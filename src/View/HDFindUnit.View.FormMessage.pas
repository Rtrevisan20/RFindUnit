unit HDFindUnit.View.FormMessage;

interface

uses
  Classes,
  Types,
  Controls,
  ExtCtrls,
  Forms,
{$IFDEF FPC}
  LCLType,
{$ENDIF}
  StdCtrls;

const
  RFU_WS_EX_NOACTIVATE = $08000000;

type
  TfrmMessage = class(TForm)
    tmrClose: TTimer;
    pnMsg   : TPanel;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure tmrCloseTimer(Sender: TObject);
  private
    procedure PrintOnCanvas(Sender: TObject);
    procedure ConfigMsg;
  protected
    class var CurTop: integer;
    FTexto: string;
    procedure CreateParams(var Params: TCreateParams); override;

    function GetPosition: TRect;
    function GetTextWidth: TSize;

    procedure SetPosition;
    procedure FitTextToEditor;
  public
    procedure DisplayMessage(const Text: string);

    class procedure ShowInfoToUser(const Text: string);
  end;

implementation

uses
{$IFDEF FPC}
  Graphics,
{$ELSE}
  TransparentCanvas,
  Vcl.Graphics,
  Winapi.Windows,
{$ENDIF}
  SysUtils,
  HDFindUnit.Model.DelphiVlcWrapper,
  Log4Pascal;

const
  BASE_MARGIN_PADING  = 5;
  BASE_COORNER_MARGIN = 10;
  BASE_LINE_HEIGHT    = 30;
  FONT_NAME       = 'Courier New';
  FONT_SIZE       = 13;
  FONT_COLOR      = $000146A5;
  BRUSH_COLOR     = $00CCE6FF;

// Sizes in pixels at 96 DPI, scaled to the screen DPI (HiDPI). The font is
// set in points and scales by itself.
function DpiScale(Value: Integer): Integer;
begin
  Result := (Value * Screen.PixelsPerInch + 48) div 96;
end;

function MARGIN_PADING: Integer;
begin
  Result := DpiScale(BASE_MARGIN_PADING);
end;

function COORNER_MARGIN: Integer;
begin
  Result := DpiScale(BASE_COORNER_MARGIN);
end;

function LINE_HEIGHT: Integer;
begin
  Result := DpiScale(BASE_LINE_HEIGHT);
end;

{$IFDEF FPC}
{$R *.lfm}
{$ELSE}
{$R *.dfm}
{$ENDIF}

procedure TfrmMessage.Button1Click(Sender: TObject);
begin
  PrintOnCanvas(Sender);
end;

procedure TfrmMessage.ConfigMsg;
var
  TextSize: TSize;
begin
  TextSize          := GetTextWidth;
  pnMsg.Width       := TextSize.cx + COORNER_MARGIN * 2 + MARGIN_PADING;
  pnMsg.Color       := BRUSH_COLOR;
  pnMsg.Font.Name   := FONT_NAME;
  pnMsg.Font.Size   := FONT_SIZE;
  pnMsg.Font.Color  := FONT_COLOR;
{$IFDEF FPC}
  pnMsg.Caption     := '';
{$ELSE}
  pnMsg.Caption     := FTexto;
{$ENDIF}
end;

procedure TfrmMessage.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.ExStyle := WS_EX_TRANSPARENT or WS_EX_TOPMOST or RFU_WS_EX_NOACTIVATE;
end;

procedure TfrmMessage.SetPosition;
var
  OpenRect: TRect;
  TextSize: TSize;
begin
  OpenRect  := GetPosition;
  TextSize  := GetTextWidth;
  Top       := OpenRect.Top + CurTop;
  CurTop    := CurTop + LINE_HEIGHT;
  if OpenRect.Left <> OpenRect.Right then
   begin
    Width := TextSize.cx + COORNER_MARGIN * 2 + MARGIN_PADING;
    Left := OpenRect.Right - Width - COORNER_MARGIN * 2;
    Top := Top + COORNER_MARGIN;
   end else
    Left := OpenRect.Left;

  BringToFront;
end;

class procedure TfrmMessage.ShowInfoToUser(const Text: string);
var
  MsgForm: TfrmMessage;
begin
  Logger.Info('TfrmMessage.ShowInfoToUser: Criando form para: ' + Copy(Text, 1, 80));
  MsgForm := TfrmMessage.Create(Application);
  MsgForm.DisplayMessage(Text);
  Logger.Info('TfrmMessage.ShowInfoToUser: Form criado e exibido.');
end;

procedure TfrmMessage.FitTextToEditor;
var
  EditorRect: TRect;
  MaxWidth: Integer;
begin
  // The message is drawn on a single line: line breaks become separators and
  // a text wider than the editor is cut, so the window never leaves the
  // screen (e.g. a long list of unused units).
  FTexto := StringReplace(FTexto, #13#10, ' | ', [rfReplaceAll]);
  FTexto := StringReplace(FTexto, #10, ' | ', [rfReplaceAll]);
  FTexto := StringReplace(FTexto, #13, ' | ', [rfReplaceAll]);

  EditorRect := GetPosition;
  if EditorRect.Right - EditorRect.Left > 200 then
    MaxWidth := EditorRect.Right - EditorRect.Left - COORNER_MARGIN * 4 - MARGIN_PADING * 2
  else
    MaxWidth := Screen.Width div 2;

  if GetTextWidth.cx <= MaxWidth then
    Exit;
  while (Length(FTexto) > 4) and (GetTextWidth.cx > MaxWidth) do
    FTexto := Copy(FTexto, 1, Length(FTexto) - 4) + '...';
end;

procedure TfrmMessage.DisplayMessage(const Text: string);
begin
  FTexto    := Text;
  FitTextToEditor;
  SetPosition;
  ConfigMsg;
{$IFDEF FPC}
  Visible   := True;
  BringToFront;
{$ELSE}
  ShowWindow(Handle, SW_SHOWNOACTIVATE);
  Visible   := True;
{$ENDIF}
  Repaint;
  tmrClose.Enabled := True;
end;

procedure TfrmMessage.tmrCloseTimer(Sender: TObject);
begin
  Close;
end;

procedure TfrmMessage.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := caFree;
  CurTop := CurTop - LINE_HEIGHT;
end;

procedure TfrmMessage.FormCreate(Sender: TObject);
begin
{$IFDEF FPC}
  pnMsg.OnPaint := PrintOnCanvas;
{$ENDIF}
  Brush.Style := bsClear;
  BorderStyle := bsNone;
end;

function TfrmMessage.GetPosition: TRect;
begin
  Result := TDelphiVLCWrapper.GetEditorRect;
end;

{$IFDEF FPC}
function TfrmMessage.GetTextWidth: TSize;
begin
  pnMsg.Canvas.Font.Name := FONT_NAME;
  pnMsg.Canvas.Font.Size := FONT_SIZE;
  Result := pnMsg.Canvas.TextExtent(FTexto);
end;
{$ELSE}
function TfrmMessage.GetTextWidth: TSize;
var
  GlassCanvas: TTransparentCanvas;
begin
  GlassCanvas := TTransparentCanvas.Create(ClientWidth, ClientHeight);
  try
    GlassCanvas.Font.Name  := FONT_NAME;
    GlassCanvas.Font.Size  := FONT_SIZE;
    GlassCanvas.Font.Color := FONT_COLOR;

    Result := GlassCanvas.TextExtent(FTexto);
  finally
    GlassCanvas.Free;
  end;
end;
{$ENDIF}

{$IFDEF FPC}
procedure TfrmMessage.PrintOnCanvas(Sender: TObject);
var
  C: TCanvas;
begin
  try
    C := pnMsg.Canvas;
    C.Font.Name := FONT_NAME;
    C.Font.Size := FONT_SIZE;
    C.Brush.Style := bsClear;

    C.Pen.Width := 1;
    C.Pen.Color := $004080FF;
    C.Rectangle(0, 0, pnMsg.ClientWidth - 1, pnMsg.ClientHeight - 1);

    C.Font.Color := clBlack;
    C.TextOut(COORNER_MARGIN + MARGIN_PADING + 1, MARGIN_PADING + 1, FTexto);

    C.Font.Color := FONT_COLOR;
    C.TextOut(COORNER_MARGIN + MARGIN_PADING, MARGIN_PADING, FTexto);
  except
    on E: Exception do
    begin
      Logger.Error('TfrmMessage.PrintOnCanvas: %s', [E.Message]);
      {$IFDEF RAISEMAD} raise; {$ENDIF}
    end;
  end;
end;
{$ELSE}
procedure TfrmMessage.PrintOnCanvas(Sender: TObject);
var
  TextSize: TSize;
  GlassCanvas: TTransparentCanvas;
begin
  try
    GlassCanvas := TTransparentCanvas.Create(ClientWidth, ClientHeight);
    try
      GlassCanvas.Font.Name  := FONT_NAME;
      GlassCanvas.Font.Size  := FONT_SIZE;
      GlassCanvas.Font.Color := FONT_COLOR;

      TextSize := GlassCanvas.TextExtent(FTexto);

      GlassCanvas.Pen.Width   := 1;
      GlassCanvas.Pen.Color   := $004080FF;
      GlassCanvas.Brush.Color := $00CCE6FF;
      GlassCanvas.Rectangle(COORNER_MARGIN, 0,
          TextSize.cx + COORNER_MARGIN + MARGIN_PADING + MARGIN_PADING, LINE_HEIGHT, 240);

      GlassCanvas.GlowTextOutBackColor(COORNER_MARGIN + MARGIN_PADING, MARGIN_PADING, 0,
            FTexto, clBlack, taLeftJustify, 10, 255);

      GlassCanvas.DrawToGlass(0, 0, Canvas.Handle);
    finally
      GlassCanvas.Free;
    end;
  except
    on e: exception do
    begin
      Logger.Error('TfrmMessage.PrintOnCanvas: %s', [E.Message]);
      {$IFDEF RAISEMAD} raise; {$ENDIF}
    end;
  end;
end;
{$ENDIF}

end.