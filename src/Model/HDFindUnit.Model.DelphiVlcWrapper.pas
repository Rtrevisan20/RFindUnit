unit HDFindUnit.Model.DelphiVlcWrapper;

interface

uses
{$IFDEF FPC}
  Classes,
  Types;
{$ELSE}
  Winapi.Windows;
{$ENDIF}

type
  TDelphiVLCWrapper = class(TObject)
  private
{$IFNDEF FPC}
    class procedure FindEditorHandle;
{$ENDIF}
  public
    class function GetEditorRect: TRect;
    class function GetEditorControlHandle: THandle;
  end;

implementation

uses
{$IFDEF FPC}
  Controls,
  SrcEditorIntf;
{$ELSE}
  Winapi.Messages;
{$ENDIF}

{$IFNDEF FPC}
var
  FFound: Boolean;
  FEditHandler: Cardinal;

{ TDelphiVLCWrapper }

function EnumChildProc(AHandle: HWND; Params: LPARAM): BOOL; stdcall;
var
  Buffer: array[0..255] of Char;
begin
  // EnumChildWindows already walks all descendants: no recursion needed.
  Result := True;
  GetClassName(AHandle, Buffer, Length(Buffer) - 1);
  if (string(Buffer) = 'TEditControl') and IsWindowVisible(AHandle) then
  begin
    FEditHandler := AHandle;
    FFound := True;
    Result := False;
  end;
end;

class procedure TDelphiVLCWrapper.FindEditorHandle;
var
  DelphiHand: HWND;
begin
  // Searched again on every call: the editor window changes (docked/floating
  // editors, closed views), so a cached handle goes stale.
  FFound := False;
  FEditHandler := 0;
  DelphiHand := FindWindow('TAppBuilder', nil);
  if DelphiHand <> 0 then
    EnumChildWindows(DelphiHand, @EnumChildProc, 0);
end;

class function TDelphiVLCWrapper.GetEditorRect: TRect;
begin
  FindEditorHandle;
  if (not FFound) or (not Winapi.Windows.GetWindowRect(FEditHandler, Result)) then
  begin
    Result.Left := 20;
    Result.Top := 20;
    Result.Right := 20;
    Result.Bottom := 20;
  end;
end;

class function TDelphiVLCWrapper.GetEditorControlHandle: THandle;
begin
  FindEditorHandle;
  Result := FEditHandler;
end;
{$ENDIF}

{$IFDEF FPC}
class function TDelphiVLCWrapper.GetEditorRect: TRect;
var
  Editor: TSourceEditorInterface;
  EditorCtl: TWinControl;
begin
  Result := Rect(20, 20, 20, 20);
  if SourceEditorManagerIntf = nil then
    Exit;
  Editor := SourceEditorManagerIntf.ActiveEditor;
  if Editor = nil then
    Exit;
  EditorCtl := Editor.EditorControl;
  if EditorCtl = nil then
    Exit;
  Result.TopLeft := EditorCtl.ClientToScreen(Point(0, 0));
  Result.BottomRight := EditorCtl.ClientToScreen(Point(EditorCtl.ClientWidth, EditorCtl.ClientHeight));
end;

class function TDelphiVLCWrapper.GetEditorControlHandle: THandle;
var
  Editor: TSourceEditorInterface;
begin
  Result := 0;
  if SourceEditorManagerIntf = nil then
    Exit;
  Editor := SourceEditorManagerIntf.ActiveEditor;
  if Editor = nil then
    Exit;
  if Editor.EditorControl = nil then
    Exit;
  Result := Editor.EditorControl.Handle;
end;
{$ENDIF}

end.

