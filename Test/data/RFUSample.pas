unit RFUSample;

// Fixture of the RFindUnit tests: one declaration of each kind the parser
// indexes. Not compiled by the tests, only parsed.

interface

uses
  Classes;

type
  TRFUColor = (rcRed, rcGreen);

  IRFUService = interface
    ['{6F4A1C2E-6A3B-4C55-9A0E-1F2B3C4D5E6F}']
    procedure Run;
  end;

  TRFUPoint = record
    X, Y: Integer;
  end;

  TRFUWorker = class(TObject)
  public
    class function Build: TRFUWorker;
    procedure DoWork;
  end;

  TRFUStringsHelper = class helper for TStrings
    function JoinAll: string;
  end;

const
  RFU_MAX = 10;

resourcestring
  RFU_MSG = 'hello';

var
  RFUGlobal: Integer;

function RFUSum(A, B: Integer): Integer;
procedure RFUReset;

{$I rfusample.inc}

implementation

function RFUSum(A, B: Integer): Integer;
begin
  Result := A + B;
end;

procedure RFUReset;
begin
  RFUGlobal := 0;
end;

function RFUFromInclude: Integer;
begin
  Result := 1;
end;

class function TRFUWorker.Build: TRFUWorker;
begin
  Result := TRFUWorker.Create;
end;

procedure TRFUWorker.DoWork;
begin
end;

function TRFUStringsHelper.JoinAll: string;
begin
  Result := Text;
end;

end.
