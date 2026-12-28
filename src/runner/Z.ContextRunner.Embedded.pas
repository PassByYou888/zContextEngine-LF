unit Z.ContextRunner.Embedded;

{ 单文件便携包支持：可执行文件尾部可附加一段 ZCTXPK01 载荷，
  末尾 24 字节为 [payloadStart:QWord][payloadSize:QWord]['ZCTXEMB1']。
  桌面运行器 / Web 服务启动时自动识别并把载荷释放到
  %LOCALAPPDATA%\ZContextEngine\embedded\<payloadSize> 后运行。 }

{$mode delphi}{$H+}

interface

uses
  SysUtils, Classes;

{ 如果当前 exe 带嵌入式载荷，将其释放到本地缓存目录，返回 True，
  TargetDir 为释放目录，PkgPath 为其中 .ctxpkg 的绝对路径。 }
function EnsureEmbeddedPayloadExtracted(out TargetDir, PkgPath: string): Boolean;
function HasSelfEmbeddedPayload: Boolean;
function ExecutablePathUtf8: string;

implementation

uses
  {$IFDEF WINDOWS}Windows{$ELSE}BaseUnix{$ENDIF};

function ExecutablePathUtf8: string;
{$IFDEF WINDOWS}
var
  buf: array[0..32767] of WideChar;
  n: DWORD;
  u: UnicodeString;
begin
  n := GetModuleFileNameW(0, @buf[0], Length(buf));
  if n = 0 then
  begin
    Result := ParamStr(0);
    Exit;
  end;
  SetString(u, PWideChar(@buf[0]), n);
  Result := UTF8Encode(u);
end;
{$ELSE}
begin
  Result := ParamStr(0);
end;
{$ENDIF}

const
  KEndMagic = 'ZCTXEMB1';
  KStartMagic = 'ZCTXPK01';
  KTrailerSize = 24;

function ReadTrailer(out AStart, ASize: Int64): Boolean;
var
  fs: TFileStream;
  trailer: array[0..KTrailerSize - 1] of Byte;
  magic: string;
begin
  Result := False;
  AStart := 0;
  ASize := 0;
  if not FileExists(ExecutablePathUtf8) then Exit;
  try
    fs := TFileStream.Create(ExecutablePathUtf8, fmOpenRead or fmShareDenyNone);
    try
      if fs.Size < KTrailerSize then Exit;
      fs.Position := fs.Size - KTrailerSize;
      fs.ReadBuffer(trailer[0], KTrailerSize);
      SetString(magic, PAnsiChar(@trailer[16]), 8);
      if magic <> KEndMagic then Exit;
      Move(trailer[0], AStart, 8);
      Move(trailer[8], ASize, 8);
      if (AStart < 0) or (ASize <= 0) or (AStart + ASize > fs.Size - KTrailerSize) then
        Exit;
      Result := True;
    finally
      fs.Free;
    end;
  except
    Result := False;
  end;
end;

function HasSelfEmbeddedPayload: Boolean;
var
  s, n: Int64;
begin
  Result := ReadTrailer(s, n);
end;

function ReadU32(fs: TFileStream): Cardinal;
var
  b: array[0..3] of Byte;
begin
  fs.ReadBuffer(b[0], 4);
  Move(b[0], Result, 4);
end;

function ReadU64(fs: TFileStream): QWord;
var
  b: array[0..7] of Byte;
begin
  fs.ReadBuffer(b[0], 8);
  Move(b[0], Result, 8);
end;

function CacheBaseDir: string;
begin
  Result := SysUtils.GetEnvironmentVariable('LOCALAPPDATA');
  if Trim(Result) = '' then
    Result := SysUtils.GetEnvironmentVariable('TEMP');
  if Trim(Result) = '' then
    Result := GetTempDir;
  Result := IncludeTrailingPathDelimiter(Result) + 'ZContextEngine\embedded';
end;

function EnsureEmbeddedPayloadExtracted(out TargetDir, PkgPath: string): Boolean;
var
  startPos, payloadSize, endPos: Int64;
  fs: TFileStream;
  magic: string;
  count, i: Cardinal;
  nameLen: Cardinal;
  nameBytes: array of Byte;
  relName, fullName: string;
  dataLen, remain, chunk: QWord;
  buf: array of Byte;
  outFs: TFileStream;
  existing: Int64;
  ok: Boolean;
begin
  Result := False;
  TargetDir := '';
  PkgPath := '';
  if not ReadTrailer(startPos, payloadSize) then Exit;
  TargetDir := IncludeTrailingPathDelimiter(CacheBaseDir) + IntToHex(payloadSize, 16);
  ForceDirectories(TargetDir);
  ok := False;
  try
    fs := TFileStream.Create(ExecutablePathUtf8, fmOpenRead or fmShareDenyNone);
    try
      fs.Position := startPos;
      SetLength(magic, 8);
      fs.ReadBuffer(magic[1], 8);
      if magic <> KStartMagic then Exit;
      count := ReadU32(fs);
      for i := 0 to count - 1 do
      begin
        nameLen := ReadU32(fs);
        if nameLen = 0 then Exit;
        SetLength(nameBytes, nameLen);
        fs.ReadBuffer(nameBytes[0], nameLen);
        SetString(relName, PAnsiChar(@nameBytes[0]), nameLen);
        relName := StringReplace(relName, '/', '\', [rfReplaceAll]);
        fullName := IncludeTrailingPathDelimiter(TargetDir) + relName;
        dataLen := ReadU64(fs);
        endPos := fs.Position + Int64(dataLen);
        if endPos > startPos + payloadSize then Exit;
        if (LowerCase(ExtractFileExt(relName)) = '.ctxpkg') and (PkgPath = '') then
          PkgPath := fullName;
        if ExtractFileDir(fullName) <> '' then
          ForceDirectories(ExtractFileDir(fullName));
        existing := -1;
        if FileExists(fullName) then
        begin
          try
            outFs := TFileStream.Create(fullName, fmOpenRead or fmShareDenyNone);
            try
              existing := outFs.Size;
            finally
              outFs.Free;
            end;
          except
            existing := -1;
          end;
        end;
        if (existing >= 0) and (UInt64(existing) = dataLen) then
        begin
          fs.Position := endPos;
          Continue;
        end;
        outFs := TFileStream.Create(fullName, fmCreate);
        try
          remain := dataLen;
          SetLength(buf, 65536);
          while remain > 0 do
          begin
            if remain > QWord(Length(buf)) then chunk := QWord(Length(buf)) else chunk := remain;
            fs.ReadBuffer(buf[0], chunk);
            outFs.WriteBuffer(buf[0], chunk);
            Dec(remain, chunk);
          end;
        finally
          outFs.Free;
        end;
      end;
      ok := PkgPath <> '';
    finally
      fs.Free;
    end;
  except
    ok := False;
  end;
  Result := ok;
end;

end.