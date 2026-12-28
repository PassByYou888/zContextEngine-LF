unit Z.Ui.Sound;

{ Small multi-voice WAV mixer for the desktop runner.

  Game resources in this repository are 16-bit PCM WAV.  WinMM's
  sndPlaySound is single-channel: starting an SFX immediately cuts the BGM.
  This unit keeps a tiny software mixer alive on a worker thread and feeds a
  waveOut device with several ~93 ms buffers, so looping BGM and one-shot SFX
  (click / sword / guard / coin ...) play together.  If no audio endpoint is
  present the worker exits quietly and the UI keeps running. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, SyncObjs, Math;

type
  TUiSoundEngine = class;

  TUiClip = class
  public
    Path: string;
    Data: array of Single; // interleaved stereo, 44100 Hz
    Frames: Int64;
  end;

  TUiVoice = class
  public
    Clip: TUiClip;
    Pos: Double;
    Volume: Single;
    Loop: Boolean;
    IsMusic: Boolean;
  end;

  TUiMixThread = class(TThread)
  private
    FEngine: TUiSoundEngine;
  protected
    procedure Execute; override;
  public
    constructor Create(AEngine: TUiSoundEngine);
  end;

  TUiSoundEngine = class
  private
    FCS: TCriticalSection;
    FClips: TStringList;
    FVoices: TList;
    FThread: TUiMixThread;
    FEnabled: Boolean;
    FMasterVolume: Single;
    FLoadedOk: Boolean;
    FStop: Boolean;
    function LoadClip(const APath: string): TUiClip;
    procedure MixLoop;
    procedure FillBuffer(ADst: PSmallInt; AFrames: Integer);
    procedure AddVoice(AClip: TUiClip; ALoop: Boolean; AVolume: Single; AIsMusic: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    procedure PlayMusic(const APath: string);
    procedure StopMusic;
    procedure PlaySound(const APath: string);
    procedure StopAll;
    procedure SetEnabled(AValue: Boolean);
    property Enabled: Boolean read FEnabled;
    property LoadedOk: Boolean read FLoadedOk;
  end;

implementation

{$IFDEF MSWINDOWS}
uses
  Windows, MMSystem;
{$ENDIF}

const
  kOutRate = 44100;
  kOutChannels = 2;
  kBufferFrames = 4096; // about 93 ms
  kBufferCount = 4;

constructor TUiMixThread.Create(AEngine: TUiSoundEngine);
begin
  inherited Create(True);
  FEngine := AEngine;
  FreeOnTerminate := False;
end;

procedure TUiMixThread.Execute;
begin
  FEngine.MixLoop;
end;

function ReadTag(AStream: TStream; out ATag: string): Boolean;
var
  b: array[0..3] of Byte;
begin
  Result := AStream.Read(b[0], 4) = 4;
  if Result then
  begin
    SetLength(ATag, 4);
    Move(b[0], ATag[1], 4);
  end;
end;

function TUiSoundEngine.LoadClip(const APath: string): TUiClip;
var
  idx, i, ch, rate, bits, fmtTag, srcFrames, outFrames: Integer;
  fullPath: string;
  fs: TFileStream;
  tag: string;
  dword: Cardinal;
  chunkSize, chunkStart, dataSize, dataStart: Int64;
  rawData: array of Byte;
  p16: PSmallInt;
  p8: PByte;
  srcPos, frac: Double;
  i0, i1: Int64;
  clip: TUiClip;
  l0, r0, l1, r1: Single;

  function SampleL(AFrame: Int64): Single;
  var
    off: Int64;
  begin
    off := AFrame * (ch * (bits div 8));
    if bits = 16 then
      Result := p16[off div 2] / 32768.0
    else if bits = 8 then
      Result := (Integer(p8[off]) - 128) / 128.0
    else
      Result := 0;
  end;

  function SampleR(AFrame: Int64): Single;
  var
    off: Int64;
  begin
    if ch < 2 then Exit(SampleL(AFrame));
    off := AFrame * (ch * (bits div 8)) + (bits div 8);
    if bits = 16 then
      Result := p16[off div 2] / 32768.0
    else if bits = 8 then
      Result := (Integer(p8[off]) - 128) / 128.0
    else
      Result := 0;
  end;

begin
  Result := nil;
  fullPath := ExpandFileName(APath);
  idx := FClips.IndexOf(fullPath);
  if idx >= 0 then Exit(TUiClip(FClips.Objects[idx]));
  if not FileExists(fullPath) then Exit;

  fmtTag := 0; ch := 0; rate := 0; bits := 0;
  dataSize := 0; dataStart := 0;
  fs := TFileStream.Create(fullPath, fmOpenRead or fmShareDenyNone);
  try
    if not ReadTag(fs, tag) or (tag <> 'RIFF') then Exit;
    fs.ReadBuffer(dword, 4);
    if not ReadTag(fs, tag) or (tag <> 'WAVE') then Exit;
    while fs.Position + 8 <= fs.Size do
    begin
      if not ReadTag(fs, tag) then Break;
      fs.ReadBuffer(dword, 4);
      chunkSize := dword;
      chunkStart := fs.Position;
      if tag = 'fmt ' then
      begin
        fs.ReadBuffer(fmtTag, 2);
        fs.ReadBuffer(ch, 2);
        fs.ReadBuffer(rate, 4);
        fs.ReadBuffer(dword, 4); // avg bytes/sec
        fs.ReadBuffer(dword, 2); // block align (recomputed below)
        fs.ReadBuffer(bits, 2);
      end
      else if tag = 'data' then
      begin
        dataStart := fs.Position;
        dataSize := Min(chunkSize, fs.Size - fs.Position);
      end;
      fs.Position := chunkStart + chunkSize + (chunkSize and 1);
      if fs.Position > fs.Size then Break;
    end;
    if (fmtTag <> 1) or (ch < 1) or (rate < 4000) or
       ((bits <> 16) and (bits <> 8)) or (dataSize <= 0) or
       (dataStart <= 0) or (dataSize > 64 * 1024 * 1024) then Exit;
    SetLength(rawData, dataSize);
    fs.Position := dataStart;
    fs.ReadBuffer(rawData[0], dataSize);
  finally
    fs.Free;
  end;

  srcFrames := dataSize div (ch * (bits div 8));
  if srcFrames <= 0 then Exit;
  outFrames := Round(srcFrames * kOutRate / rate);
  if outFrames < 1 then outFrames := 1;
  clip := TUiClip.Create;
  clip.Path := fullPath;
  clip.Frames := outFrames;
  SetLength(clip.Data, outFrames * kOutChannels);
  p16 := PSmallInt(@rawData[0]);
  p8 := PByte(@rawData[0]);
  for i := 0 to outFrames - 1 do
  begin
    srcPos := i * rate / kOutRate;
    i0 := Trunc(srcPos);
    if i0 >= srcFrames then i0 := srcFrames - 1;
    i1 := i0 + 1;
    if i1 >= srcFrames then i1 := srcFrames - 1;
    frac := srcPos - i0;
    l0 := SampleL(i0);
    r0 := SampleR(i0);
    l1 := SampleL(i1);
    r1 := SampleR(i1);
    clip.Data[i * 2] := l0 + (l1 - l0) * frac;
    clip.Data[i * 2 + 1] := r0 + (r1 - r0) * frac;
  end;
  FClips.AddObject(fullPath, clip);
  Result := clip;
end;

procedure TUiSoundEngine.AddVoice(AClip: TUiClip; ALoop: Boolean;
  AVolume: Single; AIsMusic: Boolean);
var
  i: Integer;
  v: TUiVoice;
  soundCount: Integer;
begin
  if (AClip = nil) or (not FEnabled) then Exit;
  FCS.Enter;
  try
    if AIsMusic then
    begin
      for i := FVoices.Count - 1 downto 0 do
        if TUiVoice(FVoices[i]).IsMusic then
        begin
          TUiVoice(FVoices[i]).Free;
          FVoices.Delete(i);
        end;
    end
    else
    begin
      // Restart an already-playing identical SFX and keep the pool bounded.
      for i := FVoices.Count - 1 downto 0 do
        if (not TUiVoice(FVoices[i]).IsMusic) and
           (TUiVoice(FVoices[i]).Clip = AClip) then
        begin
          TUiVoice(FVoices[i]).Free;
          FVoices.Delete(i);
        end;
      soundCount := 0;
      for i := 0 to FVoices.Count - 1 do
        if not TUiVoice(FVoices[i]).IsMusic then Inc(soundCount);
      while soundCount >= 8 do
      begin
        for i := 0 to FVoices.Count - 1 do
          if not TUiVoice(FVoices[i]).IsMusic then
          begin
            TUiVoice(FVoices[i]).Free;
            FVoices.Delete(i);
            Dec(soundCount);
            Break;
          end;
      end;
    end;
    v := TUiVoice.Create;
    v.Clip := AClip;
    v.Pos := 0;
    v.Volume := AVolume;
    v.Loop := ALoop;
    v.IsMusic := AIsMusic;
    FVoices.Add(v);
  finally
    FCS.Leave;
  end;
end;

procedure TUiSoundEngine.FillBuffer(ADst: PSmallInt; AFrames: Integer);
var
  f, i: Integer;
  l, r, s: Single;
  v: TUiVoice;
  idx: Int64;
begin
  FCS.Enter;
  try
    for f := 0 to AFrames - 1 do
    begin
      l := 0;
      r := 0;
      for i := FVoices.Count - 1 downto 0 do
      begin
        v := TUiVoice(FVoices[i]);
        if v.Pos >= v.Clip.Frames then
        begin
          if v.Loop then
            v.Pos := v.Pos - v.Clip.Frames
          else
          begin
            FVoices.Delete(i);
            v.Free;
            Continue;
          end;
        end;
        idx := Trunc(v.Pos);
        if idx < 0 then idx := 0;
        if idx >= v.Clip.Frames then
        begin
          if v.Loop then
          begin
            v.Pos := 0;
            idx := 0;
          end
          else
          begin
            FVoices.Delete(i);
            v.Free;
            Continue;
          end;
        end;
        l := l + v.Clip.Data[idx * 2] * v.Volume;
        r := r + v.Clip.Data[idx * 2 + 1] * v.Volume;
        v.Pos := v.Pos + 1.0;
      end;
      l := l * FMasterVolume;
      r := r * FMasterVolume;
      if l > 1 then l := 1 else if l < -1 then l := -1;
      if r > 1 then r := 1 else if r < -1 then r := -1;
      s := l * 32767.0;
      ADst^ := SmallInt(Round(s));
      Inc(ADst);
      s := r * 32767.0;
      ADst^ := SmallInt(Round(s));
      Inc(ADst);
    end;
  finally
    FCS.Leave;
  end;
end;

procedure TUiSoundEngine.MixLoop;
{$IFDEF MSWINDOWS}
var
  h: HWAVEOUT;
  wfx: TWAVEFORMATEX;
  hdrs: array of TWaveHdr;
  data: array of SmallInt;
  res, i, tries: Integer;
  inQueue: Integer;
{$ENDIF}
begin
{$IFDEF MSWINDOWS}
  if waveOutGetNumDevs = 0 then Exit;
  FillChar(wfx, SizeOf(wfx), 0);
  wfx.wFormatTag := WAVE_FORMAT_PCM;
  wfx.nChannels := kOutChannels;
  wfx.nSamplesPerSec := kOutRate;
  wfx.wBitsPerSample := 16;
  wfx.nBlockAlign := kOutChannels * SizeOf(SmallInt);
  wfx.nAvgBytesPerSec := kOutRate * wfx.nBlockAlign;
  wfx.cbSize := 0;
  h := 0;
  if waveOutOpen(@h, WAVE_MAPPER, @wfx, 0, 0, CALLBACK_NULL) <> 0 then Exit;
  FLoadedOk := True;
  SetLength(hdrs, kBufferCount);
  SetLength(data, kBufferFrames * kOutChannels * kBufferCount);
  for i := 0 to kBufferCount - 1 do
  begin
    FillChar(hdrs[i], SizeOf(TWaveHdr), 0);
    hdrs[i].lpData := PChar(@data[i * kBufferFrames * kOutChannels]);
    hdrs[i].dwBufferLength := kBufferFrames * kOutChannels * SizeOf(SmallInt);
    waveOutPrepareHeader(h, @hdrs[i], SizeOf(TWaveHdr));
  end;
  try
    while not FStop do
    begin
      inQueue := 0;
      for i := 0 to kBufferCount - 1 do
      begin
        if (hdrs[i].dwFlags and WHDR_INQUEUE) = 0 then
        begin
          FillBuffer(PSmallInt(hdrs[i].lpData), kBufferFrames);
          hdrs[i].dwFlags := hdrs[i].dwFlags and (not WHDR_DONE);
          if waveOutWrite(h, @hdrs[i], SizeOf(TWaveHdr)) = 0 then
            Inc(inQueue);
        end
        else
          Inc(inQueue);
      end;
      if inQueue = 0 then
        Sleep(2)
      else
        Sleep(8);
    end;
  finally
    waveOutReset(h);
    for tries := 0 to 50 do
    begin
      res := 0;
      for i := 0 to kBufferCount - 1 do
        if waveOutUnprepareHeader(h, @hdrs[i], SizeOf(TWaveHdr)) = WAVERR_STILLPLAYING then
          res := 1;
      if res = 0 then Break;
      Sleep(10);
    end;
    waveOutClose(h);
    FLoadedOk := False;
  end;
{$ENDIF}
end;

constructor TUiSoundEngine.Create;
begin
  inherited Create;
  FCS := SyncObjs.TCriticalSection.Create;
  FClips := TStringList.Create;
  FVoices := TList.Create;
  FEnabled := True;
  FMasterVolume := 0.85;
  FLoadedOk := False;
  FStop := False;
  FThread := TUiMixThread.Create(Self);
  FThread.Start;
end;

destructor TUiSoundEngine.Destroy;
var
  i: Integer;
begin
  FEnabled := False;
  FStop := True;
  if FThread <> nil then
  begin
    FThread.Terminate;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
  if FVoices <> nil then
  begin
    for i := 0 to FVoices.Count - 1 do
      TUiVoice(FVoices[i]).Free;
    FreeAndNil(FVoices);
  end;
  if FClips <> nil then
  begin
    for i := 0 to FClips.Count - 1 do
      FClips.Objects[i].Free;
    FreeAndNil(FClips);
  end;
  FreeAndNil(FCS);
  inherited Destroy;
end;

procedure TUiSoundEngine.PlayMusic(const APath: string);
var
  clip: TUiClip;
begin
  if Trim(APath) = '' then
  begin
    StopMusic;
    Exit;
  end;
  if not FEnabled then Exit;
  clip := LoadClip(APath);
  if clip <> nil then
    AddVoice(clip, True, 0.36, True);
end;

procedure TUiSoundEngine.StopMusic;
var
  i: Integer;
begin
  FCS.Enter;
  try
    for i := FVoices.Count - 1 downto 0 do
      if TUiVoice(FVoices[i]).IsMusic then
      begin
        TUiVoice(FVoices[i]).Free;
        FVoices.Delete(i);
      end;
  finally
    FCS.Leave;
  end;
end;

procedure TUiSoundEngine.PlaySound(const APath: string);
var
  clip: TUiClip;
begin
  if (not FEnabled) or (Trim(APath) = '') then Exit;
  clip := LoadClip(APath);
  if clip <> nil then
    AddVoice(clip, False, 0.82, False);
end;

procedure TUiSoundEngine.StopAll;
var
  i: Integer;
begin
  FCS.Enter;
  try
    for i := 0 to FVoices.Count - 1 do
      TUiVoice(FVoices[i]).Free;
    FVoices.Clear;
  finally
    FCS.Leave;
  end;
end;

procedure TUiSoundEngine.SetEnabled(AValue: Boolean);
begin
  if FEnabled = AValue then Exit;
  FEnabled := AValue;
  if not FEnabled then
    StopAll;
end;

end.