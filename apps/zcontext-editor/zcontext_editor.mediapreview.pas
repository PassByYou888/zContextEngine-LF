unit zcontext_editor.mediapreview;

{ Real-time resource preview backends for the zContextEngine editor.

  - Images: decoded into TPicture and painted by the editor with zoom / pan.
  - Audio : WAV/MP3/WMA through WinMM MCI (play / pause / seek / stop);
            FLAC/MP4/MKV audio through the bundled Z-MediaKit player.
  - Video : MP4/MKV/H.264/H.265 through the bundled Z-MediaKit TContainerPlayer
            (native decode + MiniAudio output), frames exposed as TBitmap.
  - WAV   : a compact peak waveform is extracted for the audio preview card. }

{$mode delphi}{$H+}

interface

uses
  SysUtils, Classes, Graphics, Windows, MMSystem,
  Z.Core, Z.MemoryRaster,
  MediaKit.Container.Types, MediaKit.Player, MediaKit.FFmpeg,
  Z.FFMPEG.Reader;

type
  TContextMediaKind = (cmkNone, cmkImage, cmkAudio, cmkVideo);

  TContextMediaPreview = class
  private
    FKind: TContextMediaKind;
    FMciAlias: string;
    FUsingMci: Boolean;
    FMciOpened: Boolean;
    FMciDurationMs: Double;
    FMciPositionMs: Double;
    FMciPlaying: Boolean;
    FAudioPlayer: TContainerPlayer;
    FVideoPlayer: TContainerPlayer;
    FFfmpegReader: TFFMPEG_Reader;
    FFfmpegRaster: TMRaster;
    FFfmpegPlaying: Boolean;
    FFfmpegStartPos: Double;
    FFfmpegStartTick: QWord;
    FFrameBmp: Graphics.TBitmap;
    FFrameValid: Boolean;
    FLastShownIndex: Integer;
    FDuration: Double;
    FPosition: Double;
    FWavePeaks: array of Single;
    FWaveClock: Double;
    FWaveSampleRate: Integer;
    FWaveChannels: Integer;
    FWaveBits: Integer;
    FWaveParsed: Boolean;
    FPlaybackAvailable: Boolean;
    FPlaybackError: string;
    FBackendLabel: string;
    procedure CloseMci;
    procedure ClosePlayers;
    procedure CloseFFmpeg;
    procedure SyncFrame(Src: TMRaster);
    function OpenMci(const APath: string; out AErr: string): Boolean;
    function OpenFFmpegVideo(const APath: string; out AErr: string): Boolean;
    procedure LoadWaveform(const APath: string);
  public
    Image: TPicture;
    Path: string;
    LastError: string;
    constructor Create;
    destructor Destroy; override;
    procedure Reset;
    function OpenImage(const APath: string; out AErr: string): Boolean;
    function OpenAudio(const APath: string; out AErr: string): Boolean;
    function OpenVideo(const APath: string; out AErr: string): Boolean;
    function Play(out AErr: string): Boolean;
    procedure Pause;
    procedure Stop;
    procedure SeekFraction(AFrac: Double);
    procedure Update;
    function IsPlaying: Boolean;
    function DurationSeconds: Double;
    function PositionSeconds: Double;
    function IsMciAudio: Boolean;
    function WavePeakCount: Integer;
    function WavePeak(AIndex: Integer): Single;
    function WaveInfoText: string;
    property Kind: TContextMediaKind read FKind;
    property FrameBitmap: Graphics.TBitmap read FFrameBmp;
    property FrameValid: Boolean read FFrameValid;
    property PlaybackAvailable: Boolean read FPlaybackAvailable;
    property PlaybackError: string read FPlaybackError;
    property BackendLabel: string read FBackendLabel;
  end;

implementation

uses
  Math, Z.PascalStrings;

const
  CMciAlias = 'zctxresmedia';

var
  GLastMciError: Cardinal = 0;

function MciCmd(const ACmd: string): Boolean;
var
  r: Cardinal;
begin
  r := mciSendStringW(PWideChar(WideString(ACmd)), nil, 0, 0);
  GLastMciError := r;
  Result := r = 0;
end;

function MciErrorText(ACode: Cardinal): string;
var
  buf: array[0..255] of WideChar;
begin
  if ACode = 0 then Exit('');
  FillChar(buf, SizeOf(buf), 0);
  if mciGetErrorStringW(ACode, @buf[0], Length(buf)) then
    Result := Trim(UTF8Encode(WideString(PWideChar(@buf[0]))))
  else
    Result := 'MCI 错误码 ' + IntToStr(ACode);
end;

function MciQuery(const ACmd: string): string;
var
  buf: array[0..255] of WideChar;
  r: Cardinal;
begin
  FillChar(buf, SizeOf(buf), 0);
  r := mciSendStringW(PWideChar(WideString(ACmd)), @buf[0], Length(buf), 0);
  GLastMciError := r;
  if r = 0 then
    Result := Trim(UTF8Encode(WideString(PWideChar(@buf[0]))))
  else
    Result := '';
end;

function MciQueryInt(const ACmd: string; ADefault: Integer = 0): Integer;
var
  s: string;
  v: Integer;
begin
  s := MciQuery(ACmd);
  if TryStrToInt(s, v) then
    Result := v
  else
    Result := ADefault;
end;

constructor TContextMediaPreview.Create;
begin
  inherited Create;
  FKind := cmkNone;
  FMciAlias := CMciAlias;
  FFrameBmp := Graphics.TBitmap.Create;
  FFrameBmp.PixelFormat := pf32bit;
  FFrameBmp.SetSize(1, 1);
  Image := TPicture.Create;
  FLastShownIndex := -1;
  FPlaybackAvailable := False;
  FPlaybackError := '';
  FBackendLabel := '';
end;

destructor TContextMediaPreview.Destroy;
begin
  Reset;
  Image.Free;
  FFrameBmp.Free;
  inherited Destroy;
end;

procedure TContextMediaPreview.CloseFFmpeg;
begin
  FFfmpegPlaying := False;
  if FFfmpegReader <> nil then
  begin
    try
      FFfmpegReader.CloseVideo;
    except
    end;
    DisposeObject(FFfmpegReader);
    FFfmpegReader := nil;
  end;
  if FFfmpegRaster <> nil then
  begin
    DisposeObject(FFfmpegRaster);
    FFfmpegRaster := nil;
  end;
end;

procedure TContextMediaPreview.CloseMci;
begin
  if FMciOpened then
  begin
    MciCmd('stop ' + FMciAlias);
    MciCmd('close ' + FMciAlias);
  end;
  FMciOpened := False;
  FUsingMci := False;
  FMciPlaying := False;
  FMciDurationMs := 0;
  FMciPositionMs := 0;
end;

procedure TContextMediaPreview.ClosePlayers;
begin
  if FAudioPlayer <> nil then
  begin
    FAudioPlayer.Stop;
    FAudioPlayer.Close;
    FreeAndNil(FAudioPlayer);
  end;
  if FVideoPlayer <> nil then
  begin
    FVideoPlayer.Stop;
    FVideoPlayer.Close;
    FreeAndNil(FVideoPlayer);
  end;
end;

procedure TContextMediaPreview.Reset;
begin
  CloseMci;
  ClosePlayers;
  CloseFFmpeg;
  FKind := cmkNone;
  Path := '';
  LastError := '';
  FDuration := 0;
  FPosition := 0;
  FWaveClock := 0;
  SetLength(FWavePeaks, 0);
  FWaveSampleRate := 0;
  FWaveChannels := 0;
  FWaveBits := 0;
  FWaveParsed := False;
  FFrameValid := False;
  FLastShownIndex := -1;
  FPlaybackAvailable := False;
  FPlaybackError := '';
  FBackendLabel := '';
  try
    if Image <> nil then
      Image.Clear;
  except
  end;
end;

function TContextMediaPreview.OpenImage(const APath: string; out AErr: string): Boolean;
begin
  AErr := '';
  Reset;
  Result := False;
  try
    Image.LoadFromFile(APath);
    if (Image.Width <= 0) or (Image.Height <= 0) then
    begin
      AErr := '图片尺寸无效';
      Exit;
    end;
    FKind := cmkImage;
    Path := APath;
    Result := True;
  except
    on E: Exception do
    begin
      AErr := E.Message;
      Image.Clear;
    end;
  end;
end;

function TContextMediaPreview.OpenMci(const APath: string; out AErr: string): Boolean;
var
  ext, cmd: string;
  tried: array of string;
  i: Integer;
  ok: Boolean;
  lastCode: Cardinal;
begin
  Result := False;
  AErr := '';
  CloseMci;
  ext := LowerCase(ExtractFileExt(APath));
  if ext = '.wav' then
  begin
    SetLength(tried, 2);
    tried[0] := 'waveaudio';
    tried[1] := '';
  end
  else
  begin
    SetLength(tried, 2);
    tried[0] := 'mpegvideo';
    tried[1] := '';
  end;
  ok := False;
  lastCode := 0;
  for i := 0 to High(tried) do
  begin
    if tried[i] <> '' then
      cmd := 'open "' + APath + '" type ' + tried[i] + ' alias ' + FMciAlias
    else
      cmd := 'open "' + APath + '" alias ' + FMciAlias;
    if MciCmd(cmd) then
    begin
      ok := True;
      Break;
    end;
    lastCode := GLastMciError;
  end;
  if not ok then
  begin
    AErr := 'MCI 无法打开该音频（' + ext + '）：' + MciErrorText(lastCode);
    Exit;
  end;
  FMciOpened := True;
  FUsingMci := True;
  MciCmd('set ' + FMciAlias + ' time format milliseconds');
  FMciDurationMs := MciQueryInt('status ' + FMciAlias + ' length', 0);
  if FMciDurationMs <= 0 then
  begin
    lastCode := GLastMciError;
    CloseMci;
    AErr := 'MCI 无法读取音频时长：' + MciErrorText(lastCode);
    Exit;
  end;
  FDuration := FMciDurationMs / 1000.0;
  FPosition := 0;
  FMciPositionMs := 0;
  FMciPlaying := False;
  FPlaybackAvailable := True;
  Result := True;
end;

procedure TContextMediaPreview.LoadWaveform(const APath: string);
var
  fs: TFileStream;
  hdr: array[0..11] of AnsiChar;
  id: array[0..3] of AnsiChar;
  chunkSize: Cardinal;
  fmtFound, dataFound: Boolean;
  fmtTagW, channelsW, bitsW, blockAlignHdr: Word;
  rateD, byteRateD: Cardinal;
  dataStart, dataSize, totalFrames, barCount, bar, frameStart, frameEnd,
  p, i, frameStep: Int64;
  buf: array of Byte;
  peak, sample, v: Double;
  sampleBytes, b0, b1, b2: Integer;
  s16: SmallInt;
  ss: Single;
begin
  SetLength(FWavePeaks, 0);
  FWaveParsed := False;
  if not FileExists(APath) then Exit;
  try
    fs := TFileStream.Create(APath, fmOpenRead or fmShareDenyWrite);
    try
      if fs.Size < 44 then Exit;
      fs.ReadBuffer(hdr, SizeOf(hdr));
      if not ((hdr[0] = 'R') and (hdr[1] = 'I') and (hdr[2] = 'F') and (hdr[3] = 'F') and
              (hdr[8] = 'W') and (hdr[9] = 'A') and (hdr[10] = 'V') and (hdr[11] = 'E')) then Exit;
      fmtFound := False;
      dataFound := False;
      fmtTagW := 0;
      channelsW := 0;
      bitsW := 0;
      blockAlignHdr := 0;
      rateD := 0;
      byteRateD := 0;
      dataStart := 0;
      dataSize := 0;
      while fs.Position + 8 <= fs.Size do
      begin
        fs.ReadBuffer(id, 4);
        fs.ReadBuffer(chunkSize, 4);
        if (id[0] = 'f') and (id[1] = 'm') and (id[2] = 't') and (id[3] = ' ') then
        begin
          if chunkSize >= 16 then
          begin
            fs.ReadBuffer(fmtTagW, 2);
            fs.ReadBuffer(channelsW, 2);
            fs.ReadBuffer(rateD, 4);
            fs.ReadBuffer(byteRateD, 4);
            fs.ReadBuffer(blockAlignHdr, 2);
            fs.ReadBuffer(bitsW, 2);
            fmtFound := True;
            if chunkSize > 16 then
              fs.Position := fs.Position + Int64(chunkSize - 16);
          end
          else
            fs.Position := fs.Position + Int64(chunkSize);
          if (chunkSize and 1) <> 0 then
            fs.Position := fs.Position + 1;
        end
        else if (id[0] = 'd') and (id[1] = 'a') and (id[2] = 't') and (id[3] = 'a') then
        begin
          dataStart := fs.Position;
          dataSize := chunkSize;
          dataFound := True;
          Break;
        end
        else
          fs.Position := fs.Position + Int64(chunkSize) + Int64(chunkSize and 1);
      end;
      if (not fmtFound) or (not dataFound) or (channelsW <= 0) or (rateD <= 0) then
        Exit;
      if (fmtTagW <> 1) or ((bitsW <> 8) and (bitsW <> 16) and (bitsW <> 24)) then
        Exit;
      sampleBytes := bitsW div 8;
      if sampleBytes <= 0 then Exit;
      blockAlignHdr := blockAlignHdr;
      if dataSize < Int64(channelsW) * sampleBytes then Exit;
      if dataStart + Int64(dataSize) > fs.Size then
        dataSize := fs.Size - dataStart;
      totalFrames := Int64(dataSize) div (Int64(channelsW) * sampleBytes);
      if totalFrames <= 0 then Exit;
      FWaveSampleRate := rateD;
      FWaveChannels := channelsW;
      FWaveBits := bitsW;
      if FDuration <= 0 then
        FDuration := totalFrames / rateD;
      FWaveParsed := True;
      barCount := 180;
      if totalFrames < barCount then barCount := totalFrames;
      if barCount < 8 then barCount := 8;
      SetLength(FWavePeaks, barCount);
      frameStep := totalFrames div barCount;
      if frameStep < 1 then frameStep := 1;
      // Read the data chunk in one buffer when reasonably sized.
      if dataSize > 32 * 1024 * 1024 then
        dataSize := 32 * 1024 * 1024;
      SetLength(buf, dataSize);
      fs.Position := dataStart;
      fs.ReadBuffer(buf[0], dataSize);
      for bar := 0 to barCount - 1 do
      begin
        frameStart := bar * frameStep;
        frameEnd := frameStart + frameStep;
        if frameEnd > totalFrames then frameEnd := totalFrames;
        peak := 0;
        for i := frameStart to frameEnd - 1 do
        begin
          p := i * Int64(channelsW) * sampleBytes;
          if p + sampleBytes > Int64(dataSize) then Break;
          if bitsW = 8 then
            sample := (Integer(buf[p]) - 128) / 128.0
          else if bitsW = 16 then
          begin
            b0 := buf[p];
            b1 := buf[p + 1];
            s16 := SmallInt((Word(b1) shl 8) or Word(b0));
            sample := s16 / 32768.0;
          end
          else
          begin
            b0 := buf[p];
            b1 := buf[p + 1];
            b2 := buf[p + 2];
            if b2 >= 128 then b2 := b2 - 256;
            sample := ((b2 shl 16) or (b1 shl 8) or b0) / 8388608.0;
          end;
          v := Abs(sample);
          if v > peak then peak := v;
        end;
        if peak > 1 then peak := 1;
        ss := peak;
        FWavePeaks[bar] := ss;
      end;
    finally
      fs.Free;
    end;
  except
    SetLength(FWavePeaks, 0);
  end;
end;

function TContextMediaPreview.OpenAudio(const APath: string; out AErr: string): Boolean;
var
  ext, mciErr: string;
begin
  AErr := '';
  Reset;
  Result := False;
  ext := LowerCase(ExtractFileExt(APath));
  // Prefer the bundled MediaKit player for FLAC; container audio in MP4/MKV
  // can be handled by the video path when opened from a video resource.
  if ext = '.flac' then
  begin
    try
      FAudioPlayer := TContainerPlayer.Create;
      if FAudioPlayer.OpenFile(APath) then
      begin
        FAudioPlayer.Volume := 0.9;
        FDuration := FAudioPlayer.DurationSeconds;
        FPosition := 0;
        FKind := cmkAudio;
        Path := APath;
        FPlaybackAvailable := True;
        FPlaybackError := '';
        FBackendLabel := 'MediaKit 音频';
        Result := True;
        Exit;
      end;
      AErr := FAudioPlayer.LastError;
      FreeAndNil(FAudioPlayer);
    except
      on E: Exception do
      begin
        AErr := E.Message;
        FreeAndNil(FAudioPlayer);
      end;
    end;
    Exit;
  end;
  if OpenMci(APath, mciErr) then
  begin
    FKind := cmkAudio;
    Path := APath;
    FPlaybackAvailable := True;
    FPlaybackError := '';
    FBackendLabel := 'MCI 音频';
    if ext = '.wav' then
      LoadWaveform(APath);
    Result := True;
    Exit;
  end;
  // Last resort for WAV on a host without a sound output device: keep the
  // real waveform / duration preview available, but clearly report that
  // playback cannot start until an output device exists.
  if ext = '.wav' then
  begin
    LoadWaveform(APath);
    if FWaveParsed and (FDuration > 0) then
    begin
      FKind := cmkAudio;
      Path := APath;
      FPosition := 0;
      FPlaybackAvailable := False;
      FPlaybackError := mciErr;
      if FPlaybackError = '' then
        FPlaybackError := '当前环境没有可用的音频输出设备';
      FBackendLabel := '波形预览（无音频输出设备）';
      AErr := '';
      Result := True;
      Exit;
    end;
  end;
  // Last resort: MediaKit can still open containers such as .m4a (MP4).
  if (ext = '.m4a') or (ext = '.aac') then
  begin
    try
      FAudioPlayer := TContainerPlayer.Create;
      if FAudioPlayer.OpenFile(APath) then
      begin
        mciErr := '';
        FAudioPlayer.Volume := 0.9;
        FDuration := FAudioPlayer.DurationSeconds;
        FPosition := 0;
        FKind := cmkAudio;
        Path := APath;
        FPlaybackAvailable := True;
        FPlaybackError := '';
        FBackendLabel := 'MediaKit 音频';
        Result := True;
        Exit;
      end;
      FreeAndNil(FAudioPlayer);
    except
      FreeAndNil(FAudioPlayer);
    end;
  end;
  AErr := mciErr;
end;

procedure TContextMediaPreview.SyncFrame(Src: TMRaster);
var
  y, w, h: Integer;
  s, d: PByte;
begin
  if (Src = nil) or (Src.Width <= 0) or (Src.Height <= 0) then Exit;
  w := Src.Width;
  h := Src.Height;
  Src.ReadyBits;
  FFrameBmp.PixelFormat := pf32bit;
  if (FFrameBmp.Width <> w) or (FFrameBmp.Height <> h) then
  begin
    FFrameBmp.SetSize(w, h);
    FFrameBmp.PixelFormat := pf32bit;
  end;
  for y := 0 to h - 1 do
  begin
    s := PByte(Src.ScanLine[y]);
    d := PByte(FFrameBmp.ScanLine[y]);
    Move(s^, d^, w * SizeOf(TRColor));
  end;
  FFrameValid := True;
end;

function TContextMediaPreview.OpenFFmpegVideo(const APath: string; out AErr: string): Boolean;
var
  loadErr: string;
  frames: Int64;
  fps: Double;
begin
  Result := False;
  AErr := '';
  try
    if not MediaKitFFmpegReady then
    begin
      if not MediaKitFFmpegLoad('', loadErr) then
      begin
        AErr := 'MediaKit FFmpeg 运行时不可用：' + loadErr;
        Exit;
      end;
    end;
    FFfmpegReader := TFFMPEG_Reader.Create(TPascalString(APath), False);
    if (FFfmpegReader = nil) or (FFfmpegReader.Width <= 0) or (FFfmpegReader.Height <= 0) then
    begin
      AErr := 'MediaKit FFmpeg 无法打开视频流';
      Exit;
    end;
    FFfmpegRaster := TMRaster.Create;
    if not FFfmpegReader.ReadFrame(FFfmpegRaster, True) then
    begin
      AErr := 'MediaKit FFmpeg 无法解码首帧';
      Exit;
    end;
    SyncFrame(FFfmpegRaster);
    FDuration := FFfmpegReader.Total;
    if FDuration <= 0 then
    begin
      frames := FFfmpegReader.CurrentStream_Total_Frame;
      fps := FFfmpegReader.PSF;
      if (frames > 0) and (fps > 0) then
        FDuration := frames / fps;
    end;
    if FDuration <= 0 then
      FDuration := 1.0;
    FPosition := FFfmpegReader.Current;
    if FPosition < 0 then FPosition := 0;
    if FPosition > FDuration then FPosition := 0;
    FLastShownIndex := Integer(FFfmpegReader.Current_Frame);
    FFfmpegPlaying := False;
    FKind := cmkVideo;
    Path := APath;
    FPlaybackAvailable := True;
    FPlaybackError := '';
    FBackendLabel := 'MediaKit FFmpeg 软解';
    Result := True;
  except
    on E: Exception do
    begin
      AErr := E.Message;
      Result := False;
    end;
  end;
  if not Result then
    CloseFFmpeg;
end;

function TContextMediaPreview.OpenVideo(const APath: string; out AErr: string): Boolean;
var
  nativeErr, ffErr: string;
begin
  AErr := '';
  nativeErr := '';
  ffErr := '';
  Reset;
  Result := False;
  try
    FVideoPlayer := TContainerPlayer.Create;
    FVideoPlayer.Volume := 0.9;
    if FVideoPlayer.OpenFile(APath) then
    begin
      FDuration := FVideoPlayer.DurationSeconds;
      FPosition := 0;
      FKind := cmkVideo;
      Path := APath;
      FLastShownIndex := -1;
      FPlaybackAvailable := True;
      FPlaybackError := '';
      FBackendLabel := 'MediaKit 原生解码';
      // Render a poster frame (frame 0) without leaving playback running.
      if FVideoPlayer.HasVideo then
      begin
        if FVideoPlayer.Play then
        begin
          FVideoPlayer.Update;
          if FVideoPlayer.CurrentFrame <> nil then
          begin
            SyncFrame(FVideoPlayer.CurrentFrame);
            FLastShownIndex := FVideoPlayer.ShownFrameIndex;
          end;
          FVideoPlayer.Pause;
        end;
      end;
      Result := True;
      Exit;
    end;
    nativeErr := FVideoPlayer.LastError;
    FreeAndNil(FVideoPlayer);
  except
    on E: Exception do
    begin
      nativeErr := E.Message;
      FreeAndNil(FVideoPlayer);
      FFrameValid := False;
    end;
  end;
  if OpenFFmpegVideo(APath, ffErr) then
  begin
    Result := True;
    Exit;
  end;
  AErr := nativeErr;
  if AErr = '' then AErr := '未知解码错误';
  if ffErr <> '' then
    AErr := AErr + '；FFmpeg 回退失败：' + ffErr;
end;

function TContextMediaPreview.Play(out AErr: string): Boolean;
var
  ms: Int64;
  mode: string;
begin
  AErr := '';
  Result := False;
  if FKind = cmkAudio then
  begin
    if FMciOpened then
    begin
      mode := LowerCase(MciQuery('status ' + FMciAlias + ' mode'));
      if FMciPositionMs >= FMciDurationMs - 20 then
      begin
        MciCmd('seek ' + FMciAlias + ' to 0');
        FMciPositionMs := 0;
      end;
      if mode = 'paused' then
        Result := MciCmd('resume ' + FMciAlias)
      else
      begin
        ms := Round(FMciPositionMs);
        if ms < 0 then ms := 0;
        Result := MciCmd('play ' + FMciAlias + ' from ' + IntToStr(ms));
      end;
      FMciPlaying := Result;
      if not Result then
      begin
        AErr := 'MCI 播放失败：' + MciErrorText(GLastMciError);
        FPlaybackAvailable := False;
        FPlaybackError := AErr;
      end;
      Exit;
    end;
    if FAudioPlayer <> nil then
    begin
      Result := FAudioPlayer.Play;
      if not Result then
      begin
        AErr := FAudioPlayer.LastError;
        if AErr = '' then AErr := '当前环境无法启动音频播放';
        FPlaybackAvailable := False;
        FPlaybackError := AErr;
      end;
      Exit;
    end;
    if not FPlaybackAvailable then
    begin
      AErr := FPlaybackError;
      if AErr = '' then AErr := '当前环境没有可用的音频输出设备';
      Exit;
    end;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
    begin
      Result := FVideoPlayer.Play;
      if not Result then AErr := FVideoPlayer.LastError;
    end
    else if FFfmpegReader <> nil then
    begin
      if (FDuration > 0) and (FPosition >= FDuration - 0.03) then
      begin
        FPosition := 0;
        FFfmpegReader.Seek(0);
        if (FFfmpegRaster <> nil) and FFfmpegReader.ReadFrame(FFfmpegRaster, True) then
        begin
          SyncFrame(FFfmpegRaster);
          FLastShownIndex := Integer(FFfmpegReader.Current_Frame);
        end;
      end;
      FFfmpegStartPos := FPosition;
      FFfmpegStartTick := GetTickCount64;
      FFfmpegPlaying := True;
      Result := True;
    end;
  end;
end;

procedure TContextMediaPreview.Pause;
begin
  if FKind = cmkAudio then
  begin
    if FMciOpened and FMciPlaying then
    begin
      MciCmd('pause ' + FMciAlias);
      FMciPlaying := False;
      FMciPositionMs := MciQueryInt('status ' + FMciAlias + ' position', Round(FMciPositionMs));
    end
    else if FAudioPlayer <> nil then
      FAudioPlayer.Pause;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
      FVideoPlayer.Pause
    else if FFfmpegPlaying then
    begin
      FPosition := FFfmpegStartPos + (GetTickCount64 - FFfmpegStartTick) / 1000.0;
      if (FDuration > 0) and (FPosition > FDuration) then FPosition := FDuration;
      FFfmpegPlaying := False;
    end;
  end;
end;

procedure TContextMediaPreview.Stop;
begin
  if FKind = cmkAudio then
  begin
    if FMciOpened then
    begin
      MciCmd('stop ' + FMciAlias);
      MciCmd('seek ' + FMciAlias + ' to 0');
      FMciPlaying := False;
      FMciPositionMs := 0;
      FPosition := 0;
    end;
    if FAudioPlayer <> nil then
    begin
      FAudioPlayer.Stop;
      FPosition := 0;
    end;
    if (not FMciOpened) and (FAudioPlayer = nil) then
      FPosition := 0;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
    begin
      FVideoPlayer.Stop;
      FPosition := 0;
      FLastShownIndex := -1;
      // Stop clears the current frame; keep any captured poster frame only if
      // we have none at all.
    end
    else if FFfmpegReader <> nil then
    begin
      FFfmpegPlaying := False;
      FPosition := 0;
      FFfmpegReader.Seek(0);
      if (FFfmpegRaster <> nil) and FFfmpegReader.ReadFrame(FFfmpegRaster, True) then
      begin
        SyncFrame(FFfmpegRaster);
        FLastShownIndex := Integer(FFfmpegReader.Current_Frame);
      end;
    end;
  end;
end;

procedure TContextMediaPreview.SeekFraction(AFrac: Double);
var
  ms: Int64;
  wasPlaying: Boolean;
  mode: string;
begin
  if AFrac < 0 then AFrac := 0;
  if AFrac > 1 then AFrac := 1;
  if FKind = cmkAudio then
  begin
    if FMciOpened then
    begin
      wasPlaying := FMciPlaying;
      ms := Round(AFrac * FMciDurationMs);
      if wasPlaying then
      begin
        MciCmd('play ' + FMciAlias + ' from ' + IntToStr(ms));
      end
      else
      begin
        mode := LowerCase(MciQuery('status ' + FMciAlias + ' mode'));
        if mode = 'playing' then
          MciCmd('pause ' + FMciAlias);
        MciCmd('seek ' + FMciAlias + ' to ' + IntToStr(ms));
      end;
      FMciPositionMs := ms;
      FPosition := ms / 1000.0;
    end
    else if FAudioPlayer <> nil then
    begin
      FAudioPlayer.Seek(AFrac * FDuration);
      FPosition := AFrac * FDuration;
    end
    else
      FPosition := AFrac * FDuration;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
    begin
      FVideoPlayer.Seek(AFrac * FDuration);
      FPosition := AFrac * FDuration;
      if FVideoPlayer.State = cpsPaused then
      begin
        FVideoPlayer.Update;
        if FVideoPlayer.CurrentFrame <> nil then
        begin
          SyncFrame(FVideoPlayer.CurrentFrame);
          FLastShownIndex := FVideoPlayer.ShownFrameIndex;
        end;
      end;
    end
    else if FFfmpegReader <> nil then
    begin
      FPosition := AFrac * FDuration;
      if FPosition < 0 then FPosition := 0;
      if FPosition > FDuration then FPosition := FDuration;
      FFfmpegReader.Seek(FPosition);
      if (FFfmpegRaster <> nil) and FFfmpegReader.ReadFrame(FFfmpegRaster, True) then
      begin
        SyncFrame(FFfmpegRaster);
        FLastShownIndex := Integer(FFfmpegReader.Current_Frame);
      end;
      if FFfmpegPlaying then
      begin
        FFfmpegStartPos := FPosition;
        FFfmpegStartTick := GetTickCount64;
      end;
    end;
  end;
end;

procedure TContextMediaPreview.Update;
var
  mode: string;
  ms: Int64;
  steps: Integer;
begin
  FWaveClock := FWaveClock + 0.05;
  if FKind = cmkAudio then
  begin
    if FMciOpened then
    begin
      ms := MciQueryInt('status ' + FMciAlias + ' position', Round(FMciPositionMs));
      FMciPositionMs := ms;
      FPosition := ms / 1000.0;
      mode := LowerCase(MciQuery('status ' + FMciAlias + ' mode'));
      if (mode = 'playing') or (mode = 'paused') then
        FMciPlaying := mode = 'playing'
      else if (mode = 'stopped') or (mode = 'not ready') then
      begin
        if FMciPlaying then
        begin
          // Playback ended naturally; keep the cursor at the end so pressing
          // Play again restarts from the beginning.
          FMciPlaying := False;
          FMciPositionMs := FMciDurationMs;
          FPosition := FDuration;
        end;
      end;
    end
    else if FAudioPlayer <> nil then
    begin
      if FAudioPlayer.State = cpsPlaying then
        FAudioPlayer.Update;
      FPosition := FAudioPlayer.PositionSeconds;
    end;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
    begin
      if FVideoPlayer.State = cpsPlaying then
      begin
        FVideoPlayer.Update;
        if (FVideoPlayer.CurrentFrame <> nil) and
           ((not FFrameValid) or (FVideoPlayer.ShownFrameIndex <> FLastShownIndex)) then
        begin
          SyncFrame(FVideoPlayer.CurrentFrame);
          FLastShownIndex := FVideoPlayer.ShownFrameIndex;
        end;
      end;
      FPosition := FVideoPlayer.PositionSeconds;
      if FPosition > FDuration then FPosition := FDuration;
    end
    else if FFfmpegReader <> nil then
    begin
      if FFfmpegPlaying then
      begin
        FPosition := FFfmpegStartPos + (GetTickCount64 - FFfmpegStartTick) / 1000.0;
        if (FDuration > 0) and (FPosition >= FDuration) then
        begin
          FPosition := FDuration;
          FFfmpegPlaying := False;
        end;
        // Advance the decode cursor to the frame matching the wall clock.
        if (FFfmpegRaster <> nil) and FFfmpegPlaying then
        begin
          steps := 0;
          while FFfmpegReader.Current < FPosition - 0.01 do
          begin
            if not FFfmpegReader.ReadFrame(FFfmpegRaster, True) then
              Break;
            SyncFrame(FFfmpegRaster);
            FLastShownIndex := Integer(FFfmpegReader.Current_Frame);
            Inc(steps);
            if steps >= 6 then
              Break;
          end;
        end;
      end;
      if FPosition > FDuration then FPosition := FDuration;
      if FPosition < 0 then FPosition := 0;
    end;
  end;
end;

function TContextMediaPreview.IsPlaying: Boolean;
begin
  if FKind = cmkAudio then
  begin
    if FMciOpened then
      Result := FMciPlaying
    else if FAudioPlayer <> nil then
      Result := FAudioPlayer.State = cpsPlaying
    else
      Result := False;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
      Result := FVideoPlayer.State = cpsPlaying
    else
      Result := FFfmpegPlaying;
  end
  else
    Result := False;
end;

function TContextMediaPreview.DurationSeconds: Double;
begin
  if FKind = cmkAudio then
  begin
    if FMciOpened then
      Result := FMciDurationMs / 1000.0
    else if FAudioPlayer <> nil then
      Result := FAudioPlayer.DurationSeconds
    else
      Result := FDuration;
  end
  else if FKind = cmkVideo then
  begin
    if FVideoPlayer <> nil then
      Result := FVideoPlayer.DurationSeconds
    else
      Result := FDuration;
  end
  else
    Result := 0;
end;

function TContextMediaPreview.PositionSeconds: Double;
begin
  Result := FPosition;
end;

function TContextMediaPreview.IsMciAudio: Boolean;
begin
  Result := FUsingMci;
end;

function TContextMediaPreview.WavePeakCount: Integer;
begin
  Result := Length(FWavePeaks);
end;

function TContextMediaPreview.WavePeak(AIndex: Integer): Single;
begin
  if (AIndex >= 0) and (AIndex < Length(FWavePeaks)) then
    Result := FWavePeaks[AIndex]
  else
    Result := 0;
end;

function TContextMediaPreview.WaveInfoText: string;
begin
  Result := '';
  if (FWaveSampleRate > 0) and (FWaveChannels > 0) and (FWaveBits > 0) then
    Result := Format('%d Hz · %d 声道 · %d-bit', [FWaveSampleRate, FWaveChannels, FWaveBits]);
end;

end.