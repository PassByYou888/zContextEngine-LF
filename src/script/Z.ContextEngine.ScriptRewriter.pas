{ ****************************************************************************** }
{ * Legacy script source rewriter for Z.PascalScript                         * }
{ *                                                                          * }
{ * Legacy TextGame scripts were Pascal fragments compiled as generated      * }
{ * Delphi units against the editor-produced `Game` record.  This unit turns * }
{ * them into self-contained Z.PascalScript units that talk to the new host  * }
{ * adapter (Z.ContextEngine.ScriptHost).  Rewrites performed:               * }
{ *   - Game.InterfaceEngine            -> HostGame().Engine                 * }
{ *   - Game.NM_x / Game.T_x / Game.Node_x -> HostGame().NM/Task/Node('x')   * }
{ *   - TContext...Node(Instance.Data)  -> SelfObject()                      * }
{ *   - explicit legacy class casts     -> plain parenthesised expression    * }
{ *   - X.UserVariants['k'] := v        -> UVSet(X.UserVariants, 'k', v)     * }
{ *   - X.UserVariants['k']             -> UVGet(X.UserVariants, 'k')        * }
{ *   - legacy project script library qualifier (xyj.F / BigBoss.F -> F)     * }
{ *   - procedure OnClick(var Handled)  -> function OnClick: Boolean          * }
{ *   - DecodeDate/DecodeTime statements -> helper calls                     * }
{ *   - nmList enumeration block        -> engine.NumberCount/NumberByIndex  * }
{ ****************************************************************************** }
unit Z.ContextEngine.ScriptRewriter;

{$mode delphi}{$H+}

interface

uses SysUtils, Classes;

{ Rewrites a legacy script fragment (node/task/number script) into a complete
  Z.PascalScript unit.  AUnitName must be a valid Pascal identifier.  Every
  project library unit name is added to the generated unit's uses clause. }
function RewriteLegacyFragment(const ASource, AUnitName: string;
  AProjectUnits: TStrings; out ANotes: string): string;

{ Rewrites a legacy project script library (*.pas) into a Z.PascalScript unit. }
function RewriteLegacyLibraryUnit(const ASource: string;
  AProjectUnits: TStrings; out ANotes: string): string;

implementation

{ ------------------------------ small helpers ------------------------------ }

function AsciiLower(const s: string): string;
var
  i: Integer;
begin
  Result := s;
  for i := 1 to Length(Result) do
    if (Result[i] >= 'A') and (Result[i] <= 'Z') then
      Result[i] := Chr(Ord(Result[i]) + 32);
end;

function IsIdentStart(c: Char): Boolean; inline;
begin
  Result := (c = '_') or ((c >= 'A') and (c <= 'Z')) or ((c >= 'a') and (c <= 'z'));
end;

function IsIdentChar(c: Char): Boolean; inline;
begin
  Result := IsIdentStart(c) or ((c >= '0') and (c <= '9'));
end;

function IsWs(c: Char): Boolean; inline;
begin
  Result := c in [' ', #9, #10, #13];
end;

procedure AddNote(var ANotes: string; const s: string);
begin
  if ANotes <> '' then
    ANotes := ANotes + ' | ';
  ANotes := ANotes + s;
end;

{ Copied string literal starting at position I (s[I] must be a quote). }
function CopyStringLit(const s: string; var i: Integer): string;
var
  start: Integer;
begin
  start := i;
  Inc(i);
  while i <= Length(s) do
  begin
    if s[i] = '''' then
    begin
      if (i < Length(s)) and (s[i + 1] = '''') then
        Inc(i, 2)
      else
      begin
        Inc(i);
        Break;
      end;
    end
    else
      Inc(i);
  end;
  Result := Copy(s, start, i - start);
end;

{ Skips a comment starting at I. Returns True if a comment was skipped. }
function TrySkipComment(const s: string; var i: Integer): Boolean;
var
  start: Integer;
begin
  Result := False;
  start := i;
  if (s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/') then
  begin
    Inc(i, 2);
    while (i <= Length(s)) and (s[i] <> #10) do
      Inc(i);
    Result := True;
  end
  else if s[i] = '{' then
  begin
    Inc(i);
    while (i <= Length(s)) and (s[i] <> '}') do
      Inc(i);
    if i <= Length(s) then
      Inc(i);
    Result := True;
  end
  else if (s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*') then
  begin
    Inc(i, 2);
    while (i <= Length(s)) and not ((s[i] = '*') and (i < Length(s)) and (s[i + 1] = ')')) do
      Inc(i);
    if i <= Length(s) then
      Inc(i, 2);
    Result := True;
  end;
  if Result and (i = start) then
    Inc(i);
end;

function ReadWordAt(const s: string; var i: Integer): string;
var
  st: Integer;
begin
  st := i;
  while (i <= Length(s)) and IsIdentChar(s[i]) do
    Inc(i);
  Result := Copy(s, st, i - st);
end;

function PeekWord(const s: string; i: Integer): string;
var
  j: Integer;
begin
  j := i;
  while (j <= Length(s)) and IsWs(s[j]) do
    Inc(j);
  if (j <= Length(s)) and IsIdentStart(s[j]) then
    Result := ReadWordAt(s, j)
  else
    Result := '';
end;

{ Skips whitespace and comments starting at I (I is updated). }
procedure SkipSpaceComments(const s: string; var i: Integer);
begin
  while i <= Length(s) do
  begin
    if IsWs(s[i]) then
      Inc(i)
    else if TrySkipComment(s, i) then
    else
      Break;
  end;
end;

{ Finds the start position in Res of the designator chain ending at the end of
  Res (trailing spaces ignored).  Handles ident, dots, (...) and [...] chains. }
function FindDesignatorBaseStart(const res: string): Integer;
var
  p, depth: Integer;
  c: Char;
begin
  p := Length(res);
  while (p >= 1) and IsWs(res[p]) do
    Dec(p);
  while p >= 1 do
  begin
    c := res[p];
    if IsIdentChar(c) then
    begin
      while (p >= 1) and IsIdentChar(res[p]) do
        Dec(p);
      if (p >= 1) and (res[p] = '.') then
      begin
        Dec(p);
        Continue;
      end;
      Break;
    end
    else if (c = ')') or (c = ']') then
    begin
      depth := 0;
      while p >= 1 do
      begin
        if res[p] = ')' then
        begin
          if c = ')' then Inc(depth)
          else Dec(depth);
        end
        else if res[p] = ']' then
        begin
          if c = ']' then Inc(depth)
          else Dec(depth);
        end;
        Dec(p);
        if depth = 0 then
          Break;
      end;
      if (p >= 1) and (res[p] = '.') then
      begin
        Dec(p);
        Continue;
      end;
      Break;
    end
    else
      Break;
  end;
  Result := p + 1;
  while (Result <= Length(res)) and IsWs(res[Result]) do
    Inc(Result);
end;

{ Reads [ 'key' ] starting at I (which must point at '['). Returns key literal
  including quotes and advances I past ']'. Returns False when the bracket does
  not contain a single quoted key. }
function TryReadStringIndex(const s: string; var i: Integer; out AKeyLit: string): Boolean;
var
  j: Integer;
  lit: string;
begin
  Result := False;
  AKeyLit := '';
  j := i;
  while (j <= Length(s)) and IsWs(s[j]) do
    Inc(j);
  if (j > Length(s)) or (s[j] <> '[') then
    Exit;
  Inc(j);
  while (j <= Length(s)) and IsWs(s[j]) do
    Inc(j);
  if (j > Length(s)) or (s[j] <> '''') then
    Exit;
  lit := CopyStringLit(s, j);
  while (j <= Length(s)) and IsWs(s[j]) do
    Inc(j);
  if (j > Length(s)) or (s[j] <> ']') then
    Exit;
  Inc(j);
  i := j;
  AKeyLit := lit;
  Result := True;
end;

function FindRhsEnd(const s: string; start: Integer): Integer;
{ Returns 1-based index of the terminating ';' (or position of a top-level
  'else' / end of string).  Returns 0 when the RHS ends at 'else' and there is
  no semicolon (caller checks Terminator char). }
var
  p, depth: Integer;
  w: string;
begin
  p := start;
  depth := 0;
  while p <= Length(s) do
  begin
    if s[p] = '''' then
    begin
      CopyStringLit(s, p);
      Continue;
    end;
    if TrySkipComment(s, p) then
      Continue;
    case s[p] of
      '(', '[':
        Inc(depth);
      ')', ']':
        if depth > 0 then Dec(depth);
      ';':
        if depth = 0 then
        begin
          Result := p;
          Exit;
        end;
      'e', 'E':
        if depth = 0 then
        begin
          w := AsciiLower(PeekWord(s, p));
          if w = 'else' then
          begin
            Result := -p; // negative encodes else position
            Exit;
          end;
        end;
    end;
    Inc(p);
  end;
  Result := 0;
end;

{ Rewrites .UserVariants['key'] accesses (and simple Var['key'] when
  ASimpleBase is True, used for library units). }
function RewriteVariantIndex(const s: string; ASimpleBase: Boolean; out Notes: string): string;
var
  res, base, base2, keyLit, rhs, rhsT, word, wlower: string;
  i, j, baseStart, termPos, termChar: Integer;
  termIsElse: Boolean;
begin
  Notes := '';
  res := '';
  i := 1;
  while i <= Length(s) do
  begin
    if s[i] = '''' then
    begin
      res := res + CopyStringLit(s, i);
      Continue;
    end;
    if ((s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/')) or (s[i] = '{') or
       ((s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*')) then
    begin
      // copy comment verbatim
      j := i;
      TrySkipComment(s, j);
      res := res + Copy(s, i, j - i);
      i := j;
      Continue;
    end;

    if ASimpleBase and IsIdentStart(s[i]) and
       ((Length(res) = 0) or not (IsIdentChar(res[Length(res)]) or (res[Length(res)] = '.'))) then
    begin
      j := i;
      word := ReadWordAt(s, j);
      if (AsciiLower(word) <> 'uservariants') then
      begin
        j := i + Length(word);
        if TryReadStringIndex(s, j, keyLit) then
        begin
          j := j; // after ']'
          termPos := j;
          while (termPos <= Length(s)) and IsWs(s[termPos]) do
            Inc(termPos);
          if (termPos + 1 <= Length(s)) and (s[termPos] = ':') and (s[termPos + 1] = '=') then
          begin
            // assignment
            Inc(termPos, 2);
            termChar := FindRhsEnd(s, termPos);
            termIsElse := termChar < 0;
            if termChar < 0 then termChar := -termChar;
            if termChar > 0 then
              rhs := Copy(s, termPos, termChar - termPos)
            else
            begin
              rhs := Copy(s, termPos, Length(s) - termPos + 1);
              termChar := Length(s) + 1;
            end;
            rhsT := RewriteVariantIndex(rhs, ASimpleBase, Notes);
            res := res + 'UVSet(' + word + ', ' + keyLit + ', ' + rhsT + ')';
            if not termIsElse then
            begin
              if (termChar <= Length(s)) and (s[termChar] = ';') then
              begin
                res := res + ';';
                i := termChar + 1;
              end
              else
                i := termChar;
            end
            else
              i := termChar;
            Continue;
          end
          else
          begin
            res := res + 'UVGet(' + word + ', ' + keyLit + ')';
            i := j;
            Continue;
          end;
        end;
      end;
      res := res + word;
      i := i + Length(word);
      Continue;
    end;

    if (s[i] = '.') and (i < Length(s)) then
    begin
      j := i + 1;
      while (j <= Length(s)) and IsWs(s[j]) do
        Inc(j);
      if (j <= Length(s)) and IsIdentStart(s[j]) then
      begin
        wlower := AsciiLower(PeekWord(s, j));
        if wlower = 'uservariants' then
        begin
          baseStart := FindDesignatorBaseStart(res);
          base := Trim(Copy(res, baseStart, Length(res) - baseStart + 1));
          base2 := Copy(res, 1, baseStart - 1);
          j := j + Length('UserVariants');
          while (j <= Length(s)) and IsWs(s[j]) do
            Inc(j);
          if (j <= Length(s)) and (s[j] = '[') then
          begin
            if TryReadStringIndex(s, j, keyLit) then
            begin
              termPos := j;
              while (termPos <= Length(s)) and IsWs(s[termPos]) do
                Inc(termPos);
              if (termPos + 1 <= Length(s)) and (s[termPos] = ':') and (s[termPos + 1] = '=') then
              begin
                Inc(termPos, 2);
                termChar := FindRhsEnd(s, termPos);
                termIsElse := termChar < 0;
                if termChar < 0 then termChar := -termChar;
                if termChar > 0 then
                  rhs := Copy(s, termPos, termChar - termPos)
                else
                begin
                  rhs := Copy(s, termPos, Length(s) - termPos + 1);
                  termChar := Length(s) + 1;
                end;
                rhsT := RewriteVariantIndex(rhs, False, Notes);
                res := base2 + 'UVSet(' + base + '.UserVariants, ' + keyLit + ', ' + rhsT + ')';
                if not termIsElse then
                begin
                  if (termChar <= Length(s)) and (s[termChar] = ';') then
                  begin
                    res := res + ';';
                    i := termChar + 1;
                  end
                  else
                    i := termChar;
                end
                else
                  i := termChar;
                Continue;
              end
              else
              begin
                res := base2 + 'UVGet(' + base + '.UserVariants, ' + keyLit + ')';
                i := j;
                Continue;
              end;
            end;
          end;
        end;
      end;
    end;

    res := res + s[i];
    Inc(i);
  end;
  Result := res;
end;

{ ---------------- DecodeDate / DecodeTime statement rewrite ---------------- }

function RewriteDecodeStmt(const s: string; out Notes: string): string;
var
  i, j, p, start, depth, argStart, argIdx, k: Integer;
  word, low: string;
  args: array[0..5] of string;
  funcs: array[0..4] of string;
  funcCount: Integer;
  res: string;
begin
  Notes := '';
  res := '';
  i := 1;
  while i <= Length(s) do
  begin
    if s[i] = '''' then
    begin
      res := res + CopyStringLit(s, i);
      Continue;
    end;
    if ((s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/')) or (s[i] = '{') or
       ((s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*')) then
    begin
      j := i;
      TrySkipComment(s, j);
      res := res + Copy(s, i, j - i);
      i := j;
      Continue;
    end;
    if IsIdentStart(s[i]) and ((i = 1) or not IsIdentChar(s[i - 1])) then
    begin
      j := i;
      word := ReadWordAt(s, j);
      low := AsciiLower(word);
      if (low = 'decodedate') or (low = 'decodetime') then
      begin
        if low = 'decodedate' then
        begin
          funcs[0] := 'DateYearOf'; funcs[1] := 'DateMonthOf'; funcs[2] := 'DateDayOf';
          funcCount := 3;
        end
        else
        begin
          funcs[0] := 'TimeHourOf'; funcs[1] := 'TimeMinuteOf';
          funcs[2] := 'TimeSecondOf'; funcs[3] := 'TimeMilliSecondOf';
          funcCount := 4;
        end;
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do
          Inc(k);
        if (k <= Length(s)) and (s[k] = '(') then
        begin
          Inc(k);
          depth := 1;
          argStart := k;
          argIdx := 0;
          while (k <= Length(s)) and (depth > 0) do
          begin
            if s[k] = '''' then
            begin
              CopyStringLit(s, k);
              Continue;
            end;
            if (s[k] = '(') then Inc(depth)
            else if (s[k] = ')') then
            begin
              Dec(depth);
              if depth = 0 then
              begin
                if argIdx <= 5 then
                  args[argIdx] := Trim(Copy(s, argStart, k - argStart));
                Inc(argIdx);
                Inc(k);
                Break;
              end;
            end
            else if (s[k] = ',') and (depth = 1) then
            begin
              if argIdx <= 5 then
                args[argIdx] := Trim(Copy(s, argStart, k - argStart));
              Inc(argIdx);
              argStart := k + 1;
            end;
            Inc(k);
          end;
          p := k;
          while (p <= Length(s)) and IsWs(s[p]) do
            Inc(p);
          if (argIdx = funcCount + 1) and (p <= Length(s)) and (s[p] = ';') then
          begin
            // emit decoded assignments
            res := res + '{decoded}';
            for argIdx := 0 to funcCount - 1 do
              res := res + args[argIdx + 1] + ' := ' + funcs[argIdx] + '(' + args[0] + '); ';
            AddNote(Notes, 'rewrote ' + word);
            i := p + 1;
            Continue;
          end;
        end;
      end;
      res := res + word;
      i := j;
      Continue;
    end;
    res := res + s[i];
    Inc(i);
  end;
  Result := res;
end;

{ ---------------- OnClick(var Handled: Boolean) -> function ---------------- }

function FindRoutineEndEnd(const s: string; startPos: Integer): Integer;
{ startPos points at the beginning of a routine body (after signature).
  Returns position of the final 'end' token of that routine (1-based index of
  the 'e' character). }
var
  i, depth: Integer;
  w: string;
begin
  Result := 0;
  i := startPos;
  depth := 0;
  while i <= Length(s) do
  begin
    if s[i] = '''' then
    begin
      CopyStringLit(s, i);
      Continue;
    end;
    if ((s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/')) or (s[i] = '{') or
       ((s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*')) then
    begin
      TrySkipComment(s, i);
      Continue;
    end;
    if IsIdentStart(s[i]) and ((i = 1) or not IsIdentChar(s[i - 1])) then
    begin
      w := AsciiLower(ReadWordAt(s, i));
      if (w = 'begin') or (w = 'case') or (w = 'try') or (w = 'record') or (w = 'asm') then
        Inc(depth)
      else if w = 'end' then
      begin
        Dec(depth);
        if depth <= 0 then
        begin
          Result := i - Length('end');
          Exit;
        end;
      end;
      Continue;
    end;
    Inc(i);
  end;
end;

function RewriteOnClickVarParam(const s: string; out Notes: string): string;
var
  idx, sigEnd, bodyStart, endPos, k, procStart: Integer;
  head, p1, tail: string;
begin
  Notes := '';
  Result := s;
  // tolerant search: locate "procedure OnClick"
  idx := 0;
  k := 1;
  while k <= Length(Result) do
  begin
    if Result[k] = '''' then
    begin
      CopyStringLit(Result, k);
      Continue;
    end;
    if IsIdentStart(Result[k]) and ((k = 1) or not IsIdentChar(Result[k - 1])) then
    begin
      if AsciiLower(ReadWordAt(Result, k)) = 'procedure' then
      begin
        // try find OnClick
        p1 := '';
        // k now after 'procedure'
        while (k <= Length(Result)) and IsWs(Result[k]) do Inc(k);
        if AsciiLower(PeekWord(Result, k)) = 'onclick' then
        begin
          idx := k;
          Break;
        end;
      end
      else
      begin
        ReadWordAt(Result, k);
        Continue;
      end;
    end
    else
      Inc(k);
  end;
  if idx = 0 then
    Exit;
  // find opening '(' after OnClick
  k := idx + Length('OnClick');
  while (k <= Length(Result)) and IsWs(Result[k]) do Inc(k);
  if (k > Length(Result)) or (Result[k] <> '(') then Exit;
  sigEnd := Pos(')', Copy(Result, k, Length(Result) - k + 1));
  if sigEnd = 0 then Exit;
  sigEnd := k + sigEnd - 1;
  bodyStart := Pos('begin', AsciiLower(Copy(Result, sigEnd + 1, Length(Result) - sigEnd)));
  if bodyStart = 0 then Exit;
  bodyStart := sigEnd + bodyStart - 1;
  endPos := FindRoutineEndEnd(Result, bodyStart);
  if endPos = 0 then Exit;
  procStart := idx - 1;
  while (procStart > 1) and IsWs(Result[procStart]) do Dec(procStart);
  Dec(procStart, Length('procedure') - 1);
  if procStart < 1 then procStart := 1;
  head := Copy(Result, 1, procStart - 1);
  tail := Copy(Result, endPos, Length(Result) - endPos + 1);
  // replace signature & body
  Result := head + 'function OnClick: Boolean;' + #10 +
    'var Handled: Boolean;' + #10 +
    Copy(Result, bodyStart, endPos - bodyStart) +
    '  Result := Handled;' + #10 + tail;
  // insert Handled := False after first begin
  bodyStart := Pos('begin', Copy(Result, idx, Length(Result) - idx + 1));
  if bodyStart > 0 then
  begin
    bodyStart := idx + bodyStart - 1 + Length('begin');
    Insert(#10 + '  Handled := False;', Result, bodyStart);
  end;
  AddNote(Notes, 'rewrote OnClick(var Handled) as function');
end;

{ ---------------- Remove GetAsList(nmList) statement ----------------------- }

function RemoveGetAsListStatements(const s: string; out Notes: string): string;
var
  res, word, stmt: string;
  i, j, k, p, depth, stmtStart, endPos: Integer;
begin
  Notes := '';
  res := '';
  i := 1;
  while i <= Length(s) do
  begin
    if s[i] = '''' then
    begin
      res := res + CopyStringLit(s, i);
      Continue;
    end;
    if IsIdentStart(s[i]) and ((i = 1) or not IsIdentChar(s[i - 1])) then
    begin
      j := i;
      word := ReadWordAt(s, j);
      if AsciiLower(word) = 'getaslist' then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '(') then
        begin
          p := Pos(')', Copy(s, k, Length(s) - k + 1));
          if p > 0 then
          begin
            p := k + p - 1;
            // find end of statement including ';'
            endPos := p + 1;
            while (endPos <= Length(s)) and IsWs(s[endPos]) and (s[endPos] <> #10) do Inc(endPos);
            if (endPos <= Length(s)) and (s[endPos] = ';') then
            begin
              // check that between statement start and i the statement is the
              // legacy Game.InterfaceEngine.Number.List. call
              stmtStart := i;
              while (stmtStart > 1) and not (s[stmtStart - 1] in [';', #10, #13]) do
                Dec(stmtStart);
              stmt := Trim(Copy(s, stmtStart, i - stmtStart));
              if (stmt <> '') and (Pos('.Number.List.', stmt) > 0) then
              begin
                // remove prefix already emitted in res
                if Length(res) >= i - stmtStart then
                  SetLength(res, Length(res) - (i - stmtStart));
                AddNote(Notes, 'removed GetAsList(nmList) statement');
                i := endPos + 1;
                Continue;
              end;
            end;
          end;
        end;
      end;
      res := res + word;
      i := j;
      Continue;
    end;
    res := res + s[i];
    Inc(i);
  end;
  Result := res;
end;

const
  LegacyCastTypes: array[0..9] of string = (
    'TContextEngineInteractiveSubNode',
    'TContextEngineInteractiveNode',
    'TContextEngineInteractivePopupBackNode',
    'TContextEngineNodeRoot',
    'TContextEngineNode',
    'TTaskBase',
    'TTaskForTimeClock',
    'TNumberModule',
    'THashVariantList',
    'TObject'
  );

function IsLegacyCastType(const w: string): Boolean;
var
  i: Integer;
begin
  for i := Low(LegacyCastTypes) to High(LegacyCastTypes) do
    if SameText(w, LegacyCastTypes[i]) then
      Exit(True);
  Result := False;
end;

function IsProjectUnitWord(const w: string; AUnits: TStrings): Boolean;
var
  i: Integer;
begin
  if AUnits = nil then Exit(False);
  for i := 0 to AUnits.Count - 1 do
    if SameText(w, Trim(AUnits[i])) then
      Exit(True);
  Result := False;
end;

function MainTransform(const s: string; AProcNames, AProjectUnits: TStrings;
  out Notes: string): string; forward;

function StripAsType(const s: string; i: Integer): Integer;
{ I points at 'as' word start? returns new index after 'as Txxxx' else 0. }
var
  j: Integer;
begin
  Result := 0;
  j := i + 2;
  while (j <= Length(s)) and IsWs(s[j]) do Inc(j);
  if (j <= Length(s)) and IsIdentStart(s[j]) then
  begin
    if Copy(s, j, 1) = 'T' then
    begin
      ReadWordAt(s, j);
      Result := j;
    end;
  end;
end;

function MainTransform(const s: string; AProcNames, AProjectUnits: TStrings;
  out Notes: string): string;
var
  res, word, low, nextWord, inner, innerT, expr, exprT: string;
  i, j, k, p, depth, closePos: Integer;
  prevCh, nextCh: Char;
begin
  Notes := '';
  res := '';
  i := 1;
  while i <= Length(s) do
  begin
    if s[i] = '''' then
    begin
      res := res + CopyStringLit(s, i);
      Continue;
    end;
    if ((s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/')) or (s[i] = '{') or
       ((s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*')) then
    begin
      j := i;
      TrySkipComment(s, j);
      // preserve newlines inside comments roughly
      inner := Copy(s, i, j - i);
      for k := 1 to Length(inner) do
        if inner[k] = #10 then res := res + #10;
      i := j;
      Continue;
    end;

    if IsIdentStart(s[i]) and ((i = 1) or not IsIdentChar(s[i - 1])) then
    begin
      j := i;
      word := ReadWordAt(s, j);
      low := AsciiLower(word);

      { Game.InterfaceEngine.Number[name] / Number.Exists(name) legacy access }
      if (low = 'number') and (Length(res) >= 18) and
         (Copy(res, Length(res) - 17, 18) = 'HostGame().Engine.') then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '[') then
        begin
          depth := 1;
          p := k + 1;
          while (p <= Length(s)) and (depth > 0) do
          begin
            if s[p] = '''' then begin CopyStringLit(s, p); Continue; end;
            if s[p] = '[' then Inc(depth)
            else if s[p] = ']' then
            begin
              Dec(depth);
              if depth = 0 then Break;
            end;
            Inc(p);
          end;
          if depth = 0 then
          begin
            expr := Copy(s, k + 1, p - k - 1);
            exprT := MainTransform(expr, AProcNames, AProjectUnits, inner);
            res := Copy(res, 1, Length(res) - 7) + 'NM(' + exprT + ')';
            i := p + 1;
            Continue;
          end;
        end
        else if (k <= Length(s)) and (s[k] = '.') then
        begin
          p := k + 1;
          while (p <= Length(s)) and IsWs(s[p]) do Inc(p);
          if SameText(PeekWord(s, p), 'Exists') then
          begin
            p := p + Length('Exists');
            while (p <= Length(s)) and IsWs(s[p]) do Inc(p);
            if (p <= Length(s)) and (s[p] = '(') then
            begin
              depth := 1;
              closePos := p + 1;
              while (closePos <= Length(s)) and (depth > 0) do
              begin
                if s[closePos] = '''' then begin CopyStringLit(s, closePos); Continue; end;
                if s[closePos] = '(' then Inc(depth)
                else if s[closePos] = ')' then
                begin
                  Dec(depth);
                  if depth = 0 then Break;
                end;
                Inc(closePos);
              end;
              if depth = 0 then
              begin
                expr := Copy(s, p + 1, closePos - p - 1);
                exprT := MainTransform(expr, AProcNames, AProjectUnits, inner);
                res := Copy(res, 1, Length(res) - 7) + 'NumberExists(' + exprT + ')';
                i := closePos + 1;
                Continue;
              end;
            end;
          end;
        end;
      end;

      { Game.<...> }
      if (low = 'game') then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '.') then
        begin
          Inc(k);
          while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
          if (k <= Length(s)) and IsIdentStart(s[k]) then
          begin
            j := k;
            nextWord := ReadWordAt(s, j);
            if SameText(nextWord, 'InterfaceEngine') then
            begin
              res := res + 'HostGame().Engine';
              i := j;
              Continue;
            end
            else if SameText(Copy(nextWord, 1, 3), 'NM_') then
            begin
              res := res + 'HostGame().NM(''' + nextWord + ''')';
              i := j;
              Continue;
            end
            else if SameText(Copy(nextWord, 1, 2), 'T_') then
            begin
              res := res + 'HostGame().Task(''' + nextWord + ''')';
              i := j;
              Continue;
            end
            else if SameText(Copy(nextWord, 1, 5), 'Node_') then
            begin
              res := res + 'HostGame().Node(''' + nextWord + ''')';
              i := j;
              Continue;
            end
            else if SameText(nextWord, 'Engine') or
              SameText(nextWord, 'NM') or SameText(nextWord, 'NumberExists') or
              SameText(nextWord, 'Task') or SameText(nextWord, 'Node') then
            begin
              res := res + 'HostGame().' + nextWord;
              i := j;
              Continue;
            end
            else
            begin
              { Legacy generated Game objects exposed every interactive node
                under its arbitrary symbol name (for example Game.H_Dyn). }
              res := res + 'HostGame().Node(''' + nextWord + ''')';
              i := j;
              Continue;
            end;
          end;
        end;
      end;

      { Instance.Data }
      if low = 'instance' then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '.') then
        begin
          Inc(k);
          while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
          if SameText(PeekWord(s, k), 'Data') then
          begin
            k := k + Length('Data');
            res := res + 'SelfObject()';
            i := k;
            Continue;
          end;
        end;
      end;

      { TCoreClassListForObj.Create -> nil }
      if (low = 'tcoreclasslistforobj') then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '.') then
        begin
          Inc(k);
          while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
          if SameText(PeekWord(s, k), 'Create') then
          begin
            k := k + Length('Create');
            res := res + 'nil';
            i := k;
            Continue;
          end;
        end;
      end;

      { TObject.Create -> nil }
      if (low = 'tobject') then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '.') then
        begin
          Inc(k);
          while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
          if SameText(PeekWord(s, k), 'Create') then
          begin
            k := k + Length('Create');
            res := res + 'nil';
            i := k;
            Continue;
          end;
        end;
      end;

      { DisposeObject(x); -> removed }
      if low = 'disposeobject' then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '(') then
        begin
          depth := 0;
          closePos := 0;
          while k <= Length(s) do
          begin
            if s[k] = '''' then
            begin
              CopyStringLit(s, k);
              Continue;
            end;
            if s[k] = '(' then Inc(depth)
            else if s[k] = ')' then
            begin
              Dec(depth);
              if depth = 0 then
              begin
                closePos := k;
                Break;
              end;
            end;
            Inc(k);
          end;
          if closePos > 0 then
          begin
            k := closePos + 1;
            while (k <= Length(s)) and IsWs(s[k]) and (s[k] <> #10) do Inc(k);
            if (k <= Length(s)) and (s[k] = ';') then
              Inc(k);
            i := k;
            Continue;
          end;
        end;
      end;

      { nmList special handling }
      if low = 'nmlist' then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '.') then
        begin
          p := k + 1;
          while (p <= Length(s)) and IsWs(s[p]) do Inc(p);
          if SameText(PeekWord(s, p), 'Count') then
          begin
            res := res + 'HostGame().Engine.NumberCount';
            i := p + Length('Count');
            Continue;
          end;
        end
        else if (k <= Length(s)) and (s[k] = '[') then
        begin
          depth := 1;
          p := k + 1;
          while (p <= Length(s)) and (depth > 0) do
          begin
            if s[p] = '''' then begin CopyStringLit(s, p); Continue; end;
            if s[p] = '[' then Inc(depth)
            else if s[p] = ']' then
            begin
              Dec(depth);
              if depth = 0 then Break;
            end;
            Inc(p);
          end;
          if depth = 0 then
          begin
            expr := Copy(s, k + 1, p - k - 1);
            exprT := MainTransform(expr, AProcNames, AProjectUnits, inner);
            res := res + 'HostGame().Engine.NumberByIndex(' + exprT + ')';
            i := p + 1;
            Continue;
          end;
        end;
      end;

      { legacy cast TType(...) }
      if IsLegacyCastType(word) then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '(') then
        begin
          depth := 0;
          closePos := 0;
          p := k;
          while p <= Length(s) do
          begin
            if s[p] = '''' then begin CopyStringLit(s, p); Continue; end;
            if s[p] = '(' then Inc(depth)
            else if s[p] = ')' then
            begin
              Dec(depth);
              if depth = 0 then
              begin
                closePos := p;
                Break;
              end;
            end;
            Inc(p);
          end;
          if closePos > 0 then
          begin
            inner := Copy(s, k + 1, closePos - k - 1);
            if SameText(AsciiLower(Trim(StringReplace(inner, ' ', '', [rfReplaceAll]))), 'instance.data') then
            begin
              res := res + 'SelfObject()';
              i := closePos + 1;
              Continue;
            end;
            // TObject(nil) etc - strip cast only for object types; keep numeric casts untouched
            if SameText(word, 'TObject') then
            begin
              innerT := MainTransform(inner, AProcNames, AProjectUnits, nextWord);
              res := res + '(' + innerT + ')';
            end
            else
            begin
              innerT := MainTransform(inner, AProcNames, AProjectUnits, nextWord);
              res := res + '(' + innerT + ')';
            end;
            i := closePos + 1;
            Continue;
          end;
        end;
      end;

      { as Txxx strip }
      if (low = 'as') then
      begin
        k := StripAsType(s, i);
        if k > 0 then
        begin
          res := res + ' ';
          i := k;
          Continue;
        end;
      end;

      { project library unit qualifier: BigBoss.Foo -> Foo }
      if IsProjectUnitWord(word, AProjectUnits) then
      begin
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (k <= Length(s)) and (s[k] = '.') then
        begin
          Inc(k);
          while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
          i := k;
          Continue;
        end;
      end;

      { callback procedure name passed as last call argument -> string literal }
      if (AProcNames <> nil) and (AProcNames.IndexOf(AsciiLower(word)) >= 0) then
      begin
        // look at previous non-space character in res
        p := Length(res);
        while (p >= 1) and IsWs(res[p]) do Dec(p);
        k := j;
        while (k <= Length(s)) and IsWs(s[k]) do Inc(k);
        if (p >= 1) and (res[p] = ',') and (k <= Length(s)) and (s[k] = ')') then
        begin
          res := res + '''' + word + '''';
          i := j;
          Continue;
        end;
      end;

      res := res + word;
      i := j;
      Continue;
    end;

    res := res + s[i];
    Inc(i);
  end;
  Result := res;
end;

function CollectProcNames(const s: string): TStringList;
var
  i, j: Integer;
  w, nm: string;
begin
  Result := TStringList.Create;
  i := 1;
  while i <= Length(s) do
  begin
    if s[i] = '''' then begin CopyStringLit(s, i); Continue; end;
    if ((s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/')) or (s[i] = '{') or
       ((s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*')) then
    begin
      TrySkipComment(s, i);
      Continue;
    end;
    if IsIdentStart(s[i]) and ((i = 1) or not IsIdentChar(s[i - 1])) then
    begin
      j := i;
      w := AsciiLower(ReadWordAt(s, j));
      if (w = 'procedure') or (w = 'function') then
      begin
        while (j <= Length(s)) and IsWs(s[j]) do Inc(j);
        if (j <= Length(s)) and IsIdentStart(s[j]) then
        begin
          nm := AsciiLower(ReadWordAt(s, j));
          if Result.IndexOf(nm) < 0 then Result.Add(nm);
        end;
      end;
      i := j;
      Continue;
    end;
    Inc(i);
  end;
end;

{ Strip the legacy leading uses clause. }
function StripUsesClause(const s: string): string;
var
  i: Integer;
  low: string;
begin
  i := 1;
  while (i <= Length(s)) and IsWs(s[i]) do Inc(i);
  low := AsciiLower(Copy(s, i, 5));
  if low = 'uses ' then
  begin
    while (i <= Length(s)) and (s[i] <> ';') do
    begin
      if s[i] = '''' then CopyStringLit(s, i) else Inc(i);
    end;
    if (i <= Length(s)) and (s[i] = ';') then Inc(i);
    Result := Copy(s, i, Length(s) - i + 1);
  end
  else
    Result := s;
end;

{ Removes trailing top-level "begin ... end." block (empty main block). }
function StripTrailingMainBlock(const s: string; out ANotes: string): string;
var
  t, p, startEnd, b, i: Integer;
  inner, low: string;
begin
  ANotes := '';
  t := Length(s);
  while (t >= 1) and IsWs(s[t]) do Dec(t);
  if (t < 4) or (s[t] <> '.') then
  begin
    Result := s;
    Exit;
  end;
  p := t - 1;
  while (p >= 1) and IsWs(s[p]) do Dec(p);
  if not ((p >= 3) and (AsciiLower(Copy(s, p - 2, 3)) = 'end') and
     ((p - 3 < 1) or not IsIdentChar(s[p - 3]))) then
  begin
    Result := s;
    Exit;
  end;
  startEnd := p - 2;
  b := startEnd - 5;
  while b >= 1 do
  begin
    if (AsciiLower(Copy(s, b, 5)) = 'begin') and
       ((b = 1) or not IsIdentChar(s[b - 1])) and
       ((b + 5 > Length(s)) or not IsIdentChar(s[b + 5])) then
    begin
      inner := Copy(s, b + 5, startEnd - (b + 5));
      low := '';
      i := 1;
      while i <= Length(inner) do
      begin
        if inner[i] = '''' then
        begin
          low := low + 'S';
          CopyStringLit(inner, i);
          Continue;
        end;
        if TrySkipComment(inner, i) then Continue;
        if not IsWs(inner[i]) then low := low + inner[i];
        Inc(i);
      end;
      if low = '' then
      begin
        Result := Copy(s, 1, b - 1);
        Exit;
      end;
      Break;
    end;
    Dec(b);
  end;
  Result := s;
end;
function ExtractVarSections(const s: string; out ANotes: string): string;
{ Reorders top-level var blocks to the top of the implementation body (before
  procedures). Since a unit implementation may contain only one declaration
  stage, we collect all top-level var blocks in order and prepend them. }
var
  res, prefix, suffixes, word, wlow: string;
  i, j, k, p, depth, endPos: Integer;
  vars: string;
begin
  ANotes := '';
  vars := '';
  res := '';
  i := 1;
  while i <= Length(s) do
  begin
    // copy whitespace/comments
    if IsWs(s[i]) then
    begin
      res := res + s[i];
      Inc(i);
      Continue;
    end;
    if ((s[i] = '/') and (i < Length(s)) and (s[i + 1] = '/')) or (s[i] = '{') or
       ((s[i] = '(') and (i < Length(s)) and (s[i + 1] = '*')) then
    begin
      j := i;
      TrySkipComment(s, j);
      res := res + Copy(s, i, j - i);
      i := j;
      Continue;
    end;
    if IsIdentStart(s[i]) then
    begin
      j := i;
      word := ReadWordAt(s, j);
      wlow := AsciiLower(word);
      if wlow = 'var' then
      begin
        // collect until a top-level declaration keyword starts after ';'
        k := j;
        depth := 0;
        while k <= Length(s) do
        begin
          if s[k] = '''' then begin CopyStringLit(s, k); Continue; end;
          if ((s[k] = '/') and (k < Length(s)) and (s[k + 1] = '/')) or (s[k] = '{') or
             ((s[k] = '(') and (k < Length(s)) and (s[k + 1] = '*')) then
          begin
            TrySkipComment(s, k);
            Continue;
          end;
          if s[k] in ['(', '['] then Inc(depth)
          else if s[k] in [')', ']'] then begin if depth > 0 then Dec(depth); end;
          if depth = 0 then
          begin
            if s[k] = ';' then
            begin
              // peek next significant word
              j := k + 1;
              while (j <= Length(s)) and IsWs(s[j]) do Inc(j);
              wlow := AsciiLower(PeekWord(s, j));
              if (wlow = 'procedure') or (wlow = 'function') or (wlow = 'var') or
                 (wlow = 'const') or (wlow = 'type') or (wlow = 'begin') then
              begin
                vars := vars + Trim(Copy(s, i, k - i + 1)) + #10;
                i := k + 1;
                Break;
              end;
            end;
            if (k > j) and (AsciiLower(PeekWord(s, k)) = 'begin') then
            begin
              // var block ends before begin (defensive)
              vars := vars + Trim(Copy(s, i, k - i)) + #10;
              i := k;
              Break;
            end;
          end;
          Inc(k);
        end;
        if k > Length(s) then
        begin
          vars := vars + Trim(Copy(s, i, Length(s) - i + 1)) + #10;
          i := Length(s) + 1;
        end;
        Continue;
      end;
      if (wlow = 'procedure') or (wlow = 'function') then
      begin
        // copy full routine (signature + body through final 'end;')
        k := j;
        // find first 'begin' after signature at depth 0 (parameter lists use parens)
        depth := 0;
        while k <= Length(s) do
        begin
          if s[k] = '''' then begin CopyStringLit(s, k); Continue; end;
          if ((s[k] = '/') and (k < Length(s)) and (s[k + 1] = '/')) or (s[k] = '{') or
             ((s[k] = '(') and (k < Length(s)) and (s[k + 1] = '*')) then
          begin
            TrySkipComment(s, k);
            Continue;
          end;
          if s[k] = '(' then Inc(depth)
          else if s[k] = ')' then begin if depth > 0 then Dec(depth); end
          else if (depth = 0) and IsIdentStart(s[k]) and ((k = 1) or not IsIdentChar(s[k - 1])) then
          begin
            if AsciiLower(PeekWord(s, k)) = 'begin' then
              Break;
            ReadWordAt(s, k);
            Continue;
          end;
          Inc(k);
        end;
        // k at 'begin'
        endPos := 0;
        // use balanced scanner starting at 'begin'
        depth := 0;
        while k <= Length(s) do
        begin
          if s[k] = '''' then begin CopyStringLit(s, k); Continue; end;
          if ((s[k] = '/') and (k < Length(s)) and (s[k + 1] = '/')) or (s[k] = '{') or
             ((s[k] = '(') and (k < Length(s)) and (s[k + 1] = '*')) then
          begin
            TrySkipComment(s, k);
            Continue;
          end;
          if IsIdentStart(s[k]) and ((k = 1) or not IsIdentChar(s[k - 1])) then
          begin
            p := k;
            wlow := AsciiLower(ReadWordAt(s, p));
            if (wlow = 'begin') or (wlow = 'case') or (wlow = 'try') or (wlow = 'record') or (wlow = 'asm') then
              Inc(depth)
            else if wlow = 'end' then
            begin
              Dec(depth);
              if depth = 0 then
              begin
                endPos := p; // after 'end'
                Break;
              end;
            end;
            k := p;
            Continue;
          end;
          Inc(k);
        end;
        if endPos = 0 then
        begin
          res := res + Copy(s, i, Length(s) - i + 1);
          i := Length(s) + 1;
        end
        else
        begin
          while (endPos <= Length(s)) and (s[endPos] <> ';') do Inc(endPos);
          if endPos <= Length(s) then Inc(endPos);
          res := res + Copy(s, i, endPos - i);
          i := endPos;
        end;
        Continue;
      end;
      // other top-level keyword (const/type) - copy through; rare
      res := res + word;
      i := j;
      Continue;
    end;
    res := res + s[i];
    Inc(i);
  end;
  if vars <> '' then
    Result := vars + res
  else
    Result := res;
end;

function IsValidUtf8Text(const s: string; out HasNonAscii: Boolean): Boolean;
var
  i, n, k: Integer;
  b: Byte;
  cp: Cardinal;
begin
  Result := True;
  HasNonAscii := False;
  i := 1;
  n := Length(s);
  while i <= n do
  begin
    b := Ord(s[i]);
    if b < $80 then
    begin
      Inc(i);
      Continue;
    end;
    HasNonAscii := True;
    cp := 0;
    if (b and $E0) = $C0 then k := 1
    else if (b and $F0) = $E0 then k := 2
    else if (b and $F8) = $F0 then k := 3
    else Exit(False);
    if i + k > n then Exit(False);
    cp := b and ($3F shr k);
    Inc(i);
    while k > 0 do
    begin
      if (Ord(s[i]) and $C0) <> $80 then Exit(False);
      cp := (cp shl 6) or (Ord(s[i]) and $3F);
      Inc(i);
      Dec(k);
    end;
    if (cp > $10FFFF) or ((cp >= $D800) and (cp <= $DFFF)) then Exit(False);
  end;
end;

function EscapeNonAsciiForScript(const sRaw: string): string;
{ Z.PascalScript source is plain ASCII on FPC; non-ASCII literals break the
  tokenizer.  Normalise the incoming text to UTF-16, then encode non-ASCII
  characters inside string literals as Pascal #<codepoint> character tokens.
  The script parser (ParsePrefix -> DecodePascalTextLiteral) decodes those
  tokens into UTF-8 bytes, so both runtime expressions and const declarations
  keep the original text.  ASCII runs remain ordinary quoted literals, and
  comments keep ASCII only. }
var
  s: UnicodeString;
  i, n, start: Integer;
  c: WideChar;
  buf: UnicodeString;
  litEmitted: Boolean;
  hasNonAscii: Boolean;

  procedure FlushBuf;
  begin
    if buf <> '' then
    begin
      Result := Result + '''' + UTF8Encode(buf) + '''';
      buf := '';
      litEmitted := True;
    end;
  end;

  procedure EmitCodePoint(ACode: Cardinal);
  begin
    FlushBuf;
    Result := Result + '#' + IntToStr(ACode);
    litEmitted := True;
  end;

begin
  if IsValidUtf8Text(sRaw, hasNonAscii) and hasNonAscii then
    s := UTF8Decode(sRaw)
  else
    s := sRaw; // RTL converts using the string's codepage (GBK on this host)

  Result := '';
  i := 1;
  n := Length(s);
  while i <= n do
  begin
    c := s[i];
    if c = '''' then
    begin
      buf := '';
      litEmitted := False;
      Inc(i);
      while i <= n do
      begin
        if s[i] = '''' then
        begin
          if (i < n) and (s[i + 1] = '''') then
          begin
            buf := buf + '''''';
            Inc(i, 2);
            Continue;
          end;
          Inc(i);
          Break;
        end;
        if Ord(s[i]) < $80 then
        begin
          buf := buf + s[i];
          Inc(i);
        end
        else if (Ord(s[i]) >= $D800) and (Ord(s[i]) <= $DBFF) and
                (i < n) and (Ord(s[i + 1]) >= $DC00) and (Ord(s[i + 1]) <= $DFFF) then
        begin
          EmitCodePoint($10000 + ((Ord(s[i]) - $D800) shl 10) + (Ord(s[i + 1]) - $DC00));
          Inc(i, 2);
        end
        else
        begin
          EmitCodePoint(Ord(s[i]));
          Inc(i);
        end;
      end;
      FlushBuf;
      if not litEmitted then
        Result := Result + '''''';
      Continue;
    end;
    if ((c = '/') and (i < n) and (s[i + 1] = '/')) or
       ((c = '(') and (i < n) and (s[i + 1] = '*')) or (c = '{') then
    begin
      start := i;
      // skip comment in the UTF-16 string
      if (c = '/') and (s[i + 1] = '/') then
      begin
        Inc(i, 2);
        while (i <= n) and (s[i] <> #10) do Inc(i);
      end
      else if c = '{' then
      begin
        Inc(i);
        while (i <= n) and (s[i] <> '}') do Inc(i);
        if i <= n then Inc(i);
      end
      else
      begin
        Inc(i, 2);
        while (i <= n) and not ((s[i] = '*') and (i < n) and (s[i + 1] = ')')) do Inc(i);
        if i <= n then Inc(i, 2);
      end;
      while start < i do
      begin
        if Ord(s[start]) < $80 then
          Result := Result + UTF8Encode(UnicodeString(s[start]))
        else
          Result := Result + '?';
        Inc(start);
      end;
      Continue;
    end;
    if Ord(s[i]) < $80 then
      Result := Result + UTF8Encode(UnicodeString(s[i]))
    else
      Result := Result + '?';
    Inc(i);
  end;
end;
function NormalizeSignDigitSpacing(const s: string): string;
{ Z.PascalScript's lexer treats "+1"/"-1" (sign directly followed by a
  digit) as a signed numeric literal even in binary position, so "x-1" fails
  to parse.  Insert a space after such signs outside strings/comments. }
var
  i, n, start: Integer;
begin
  Result := '';
  i := 1;
  n := Length(s);
  while i <= n do
  begin
    if s[i] = '''' then
    begin
      Result := Result + CopyStringLit(s, i);
      Continue;
    end;
    start := i;
    if TrySkipComment(s, i) then
    begin
      Result := Result + Copy(s, start, i - start);
      Continue;
    end;
    if (s[i] in ['+', '-']) and (i < n) and (s[i + 1] in ['0'..'9']) then
    begin
      // Preserve exponent signs such as 1e-3 / 2E+5.
      if (i >= 3) and (s[i - 1] in ['e', 'E']) and (s[i - 2] in ['0'..'9']) then
      begin
        Result := Result + s[i];
        Inc(i);
        Continue;
      end;
      Result := Result + s[i] + ' ';
      Inc(i);
      Continue;
    end;
    Result := Result + s[i];
    Inc(i);
  end;
end;

function RewriteEmptyCaseBranches(const s: string; out Notes: string): string;
{ Z.PascalScript rejects an empty case branch "1,2,3:;" with
  "expression expected".  Rewrite ":" whitespace ";" (outside strings and
  comments) to an explicit empty block. }
var
  i, n, j: Integer;
begin
  Notes := '';
  Result := '';
  i := 1;
  n := Length(s);
  while i <= n do
  begin
    if s[i] = '''' then
    begin
      Result := Result + CopyStringLit(s, i);
      Continue;
    end;
    if TrySkipComment(s, i) then
      Continue;
    if (s[i] = ':') and not ((i < n) and (s[i + 1] = '=')) then
    begin
      j := i + 1;
      while (j <= n) and IsWs(s[j]) do Inc(j);
      if (j <= n) and (s[j] = ';') then
      begin
        Result := Result + ': begin end;';
        i := j + 1;
        AddNote(Notes, 'rewrote empty case branch');
        Continue;
      end;
    end;
    Result := Result + s[i];
    Inc(i);
  end;
end;
function RewriteLegacyFragment(const ASource, AUnitName: string;
  AProjectUnits: TStrings; out ANotes: string): string;
var
  procNames: TStringList;
  src, note, body: string;
  i: Integer;
begin
  ANotes := '';
  src := StringReplace(ASource, #13#10, #10, [rfReplaceAll]);
  src := StringReplace(src, #13, #10, [rfReplaceAll]);
  if (Length(src) >= 3) and (src[1] = #$EF) and (src[2] = #$BB) and (src[3] = #$BF) then
    Delete(src, 1, 3);

  procNames := CollectProcNames(src);
  try
    src := RemoveGetAsListStatements(src, note);
    if note <> '' then AddNote(ANotes, note);

    src := RewriteVariantIndex(src, False, note);
    if note <> '' then AddNote(ANotes, note);

    src := RewriteDecodeStmt(src, note);
    if note <> '' then AddNote(ANotes, note);

    src := RewriteOnClickVarParam(src, note);
    if note <> '' then AddNote(ANotes, note);

    src := RewriteEmptyCaseBranches(src, note);
    if note <> '' then AddNote(ANotes, note);

    src := StripUsesClause(src);

    body := MainTransform(src, procNames, AProjectUnits, note);
    if note <> '' then AddNote(ANotes, note);

    body := StripTrailingMainBlock(body, note);
    if note <> '' then AddNote(ANotes, note);

    body := ExtractVarSections(body, note);
    if note <> '' then AddNote(ANotes, note);

    Result := 'unit ' + AUnitName + ';' + #10 + 'interface' + #10;
    if (AProjectUnits <> nil) and (AProjectUnits.Count > 0) then
    begin
      Result := Result + 'uses ';
      for i := 0 to AProjectUnits.Count - 1 do
      begin
        if i > 0 then Result := Result + ', ';
        Result := Result + Trim(AProjectUnits[i]);
      end;
      Result := Result + ';' + #10;
    end;
    Result := EscapeNonAsciiForScript(NormalizeSignDigitSpacing(Result + 'implementation' + #10 + body + #10 + 'end.' + #10));
  finally
    procNames.Free;
  end;
end;

function RewriteLegacyLibraryUnit(const ASource: string;
  AProjectUnits: TStrings; out ANotes: string): string;
var
  procNames: TStringList;
  s, note, tail, cleaned: string;
  i, j, p: Integer;
  w: string;
begin
  ANotes := '';
  s := StringReplace(ASource, #13#10, #10, [rfReplaceAll]);
  s := StringReplace(s, #13, #10, [rfReplaceAll]);
  if (Length(s) >= 3) and (s[1] = #$EF) and (s[2] = #$BB) and (s[3] = #$BF) then
    Delete(s, 1, 3);

  // strip old uses clause after 'interface'
  i := Pos('interface', AsciiLower(s));
  if i > 0 then
  begin
    j := i + Length('interface');
    while (j <= Length(s)) and IsWs(s[j]) do Inc(j);
    if AsciiLower(Copy(s, j, 4)) = 'uses' then
    begin
      while (j <= Length(s)) and (s[j] <> ';') do Inc(j);
      if (j <= Length(s)) then Inc(j);
      Delete(s, i + Length('interface'), j - (i + Length('interface')));
    end;
  end;

  procNames := CollectProcNames(s);
  try
    s := RewriteVariantIndex(s, False, note);
    if note <> '' then AddNote(ANotes, note);
    s := RewriteVariantIndex(s, True, note);
    if note <> '' then AddNote(ANotes, note);
    s := RewriteDecodeStmt(s, note);
    if note <> '' then AddNote(ANotes, note);
    s := MainTransform(s, procNames, AProjectUnits, note);
    if note <> '' then AddNote(ANotes, note);

    // strip trailing empty initialization/finalization sections
    i := Pos('initialization', AsciiLower(s));
    if i > 0 then
    begin
      tail := Copy(s, i, Length(s) - i + 1);
      // remove comments and whitespace for test
      cleaned := '';
      j := 1;
      while j <= Length(tail) do
      begin
        if tail[j] = '''' then
        begin
          cleaned := cleaned + 'STR';
          CopyStringLit(tail, j);
          Continue;
        end;
        if TrySkipComment(tail, j) then Continue;
        if not IsWs(tail[j]) then
          cleaned := cleaned + tail[j];
        Inc(j);
      end;
      if (AsciiLower(cleaned) = 'initializationfinalizationend.') or
         (AsciiLower(cleaned) = 'initializationend.') then
      begin
        s := Copy(s, 1, i - 1) + 'end.' + #10;
        AddNote(ANotes, 'stripped empty initialization/finalization');
      end;
    end;

    Result := EscapeNonAsciiForScript(NormalizeSignDigitSpacing(s));
  finally
    procNames.Free;
  end;
end;

end.
