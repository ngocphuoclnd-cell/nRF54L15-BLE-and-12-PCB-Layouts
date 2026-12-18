{..............................................................................}
{ nRF54L15_Node_Gen.pas                                                        }
{ Altium Designer 26 DelphiScript — Phase 1 Schematic & Library Generator      }
{ Target: 25 x 35 mm BLE 2.4 GHz Environmental Sensor Node (nRF54L15 + BME280)  }
{                                                                              }
{ Entrypoint: procedure GenerateAll;                                           }
{                                                                              }
{ Isolation Guarantee:                                                         }
{   - Immediately detaches newly created .SchLib and .SchDoc from any focused  }
{     project (exercise.PrjPcb) via Proj.DM_RemoveSourceDocument.              }
{   - Saves ONLY to:                                                           }
{       d:\Altium26\12Layout_PCB\exercise\scripts\generated\nRF54L15_Node.SchLib }
{       d:\Altium26\12Layout_PCB\exercise\scripts\generated\nRF54L15_Node_Generated.SchDoc }
{   - NEVER modifies or saves exercise.PrjPcb, exercise.SchDoc, exercise.PcbDoc }
{..............................................................................}

const
    GEN_DIR        = 'd:\Altium26\12Layout_PCB\exercise\scripts\generated';
    OUT_SCHLIB     = 'd:\Altium26\12Layout_PCB\exercise\scripts\generated\nRF54L15_Node.SchLib';
    OUT_SCHDOC     = 'd:\Altium26\12Layout_PCB\exercise\scripts\generated\nRF54L15_Node_Generated.SchDoc';
    OUT_LOG        = 'd:\Altium26\12Layout_PCB\exercise\scripts\generated\generation_log.txt';

    COLOR_BODY_BG  = $00B0FFFF; // Standard schematic symbol yellow (BGR)
    COLOR_BODY_FG  = $00FF0000; // Standard schematic symbol blue (BGR)
    COLOR_BOX_FG   = $00804000; // Dark slate blue for functional block borders
    COLOR_TITLE_FG = $00800000; // Navy for block title labels

var
    GenLog : TStringList;

{..............................................................................}
{ Logging & Isolation Helpers                                                  }
{..............................................................................}

procedure LogLine(Msg: String);
begin
    if (GenLog <> nil) then
        GenLog.Add(Msg);
end;

procedure DetachFromFocusedProject(DocName: String);
var
    Proj : IProject;
begin
    if (GetWorkspace = nil) then Exit;
    Proj := GetWorkspace.DM_FocusedProject;
    if (Proj <> nil) then
    begin
        if (Pos('Free Documents', Proj.DM_ProjectFileName) = 0) then
        begin
            Proj.DM_RemoveSourceDocument(DocName);
            LogLine('Detached ' + DocName + ' from ' + Proj.DM_ProjectFileName);
        end;
    end;
end;

function SaveGeneratedDoc(DocName: String; TargetPath: String; DocKind: String): Boolean;
var
    ServerDoc : IServerDocument;
begin
    Result := False;
    ServerDoc := Client.GetDocumentByPath(DocName);
    if (ServerDoc = nil) and (Client.CurrentView <> nil) then
        ServerDoc := Client.CurrentView.OwnerDocument;
    if (ServerDoc = nil) then
    begin
        LogLine('ERROR: Could not find IServerDocument for ' + DocName);
        Exit;
    end;

    if FileExists(TargetPath) then
        DeleteFile(TargetPath);

    ServerDoc.Modified := True;
    if ServerDoc.DoSafeChangeFileNameAndSave(TargetPath, DocKind) then
    begin
        ServerDoc.Modified := True;
        ServerDoc.DoFileSave('');
        Result := True;
        LogLine('Saved ' + DocKind + ' -> ' + TargetPath);
    end
    else
        LogLine('ERROR: DoSafeChangeFileNameAndSave failed for ' + TargetPath);
end;

{..............................................................................}
{ Schematic Library Primitive Helpers                                          }
{..............................................................................}

procedure AddLibPin(Comp: ISch_Component; PinNum, PinName: String;
                    Elec: TPinElectrical; Orient: TRotationBy90;
                    XMils, YMils, LenMils: Integer;
                    ShowName, ShowDesig: Boolean);
var
    P : ISch_Pin;
begin
    P := SchServer.SchObjectFactory(ePin, eCreate_Default);
    if (P = nil) then Exit;
    P.Designator := PinNum;
    P.Name := PinName;
    P.Electrical := Elec;
    P.Orientation := Orient;
    P.Location := Point(MilsToCoord(XMils), MilsToCoord(YMils));
    P.PinLength := MilsToCoord(LenMils);
    P.ShowName := ShowName;
    P.ShowDesignator := ShowDesig;
    P.OwnerPartId := 1;
    P.OwnerPartDisplayMode := 0;
    Comp.AddSchObject(P);
end;

procedure AddLibRect(Comp: ISch_Component; X1Mils, Y1Mils, X2Mils, Y2Mils: Integer;
                     IsSolid: Boolean);
var
    R : ISch_Rectangle;
begin
    R := SchServer.SchObjectFactory(eRectangle, eCreate_Default);
    if (R = nil) then Exit;
    R.LineWidth := eSmall;
    R.IsSolid := IsSolid;
    R.Color := COLOR_BODY_FG;
    R.AreaColor := COLOR_BODY_BG;
    R.Location := Point(MilsToCoord(X1Mils), MilsToCoord(Y1Mils));
    R.Corner := Point(MilsToCoord(X2Mils), MilsToCoord(Y2Mils));
    R.OwnerPartId := 1;
    R.OwnerPartDisplayMode := 0;
    Comp.AddSchObject(R);
end;

procedure AddLibLine(Comp: ISch_Component; X1Mils, Y1Mils, X2Mils, Y2Mils: Integer;
                     Width: TSize);
var
    L : ISch_Line;
begin
    L := SchServer.SchObjectFactory(eLine, eCreate_Default);
    if (L = nil) then Exit;
    L.LineWidth := Width;
    L.Color := COLOR_BODY_FG;
    L.Location := Point(MilsToCoord(X1Mils), MilsToCoord(Y1Mils));
    L.Corner := Point(MilsToCoord(X2Mils), MilsToCoord(Y2Mils));
    L.OwnerPartId := 1;
    L.OwnerPartDisplayMode := 0;
    Comp.AddSchObject(L);
end;

procedure AddLibArc(Comp: ISch_Component; CXMils, CYMils, RadMils: Integer;
                    StartAng, EndAng: Double);
var
    A : ISch_Arc;
begin
    A := SchServer.SchObjectFactory(eArc, eCreate_Default);
    if (A = nil) then Exit;
    A.LineWidth := eSmall;
    A.Color := COLOR_BODY_FG;
    A.Location := Point(MilsToCoord(CXMils), MilsToCoord(CYMils));
    A.Radius := MilsToCoord(RadMils);
    A.StartAngle := StartAng;
    A.EndAngle := EndAng;
    A.OwnerPartId := 1;
    A.OwnerPartDisplayMode := 0;
    Comp.AddSchObject(A);
end;

procedure AddLibPolygon(Comp: ISch_Component; IsSolid: Boolean;
                        X1, Y1, X2, Y2, X3, Y3: Integer);
var
    Poly : ISch_Polygon;
begin
    Poly := SchServer.SchObjectFactory(ePolygon, eCreate_Default);
    if (Poly = nil) then Exit;
    Poly.LineWidth := eSmall;
    Poly.IsSolid := IsSolid;
    Poly.Color := COLOR_BODY_FG;
    Poly.AreaColor := COLOR_BODY_BG;
    Poly.VerticesCount := 3;
    Poly.Vertex[1] := Point(MilsToCoord(X1), MilsToCoord(Y1));
    Poly.Vertex[2] := Point(MilsToCoord(X2), MilsToCoord(Y2));
    Poly.Vertex[3] := Point(MilsToCoord(X3), MilsToCoord(Y3));
    Poly.OwnerPartId := 1;
    Poly.OwnerPartDisplayMode := 0;
    Comp.AddSchObject(Poly);
end;

procedure SetCompFootprint(Comp: ISch_Component; FootprintName: String);
var
    Iter  : ISch_Iterator;
    Impl  : ISch_Implementation;
    Found : Boolean;
begin
    if (Comp = nil) or (FootprintName = '') then Exit;
    Found := False;
    Iter := Comp.SchIterator_Create;
    Iter.AddFilter_ObjectSet(MkSet(eImplementation));
    Impl := Iter.FirstSchObject;
    while (Impl <> nil) do
    begin
        if (UpperCase(Impl.ModelType) = 'PCBLIB') then
        begin
            if not Found then
            begin
                Impl.ModelName := FootprintName;
                Impl.IsCurrent := True;
                Impl.UseComponentLibrary := True;
                Found := True;
            end
            else
                Impl.IsCurrent := False;
        end;
        Impl := Iter.NextSchObject;
    end;
    Comp.SchIterator_Destroy(Iter);

    if not Found then
    begin
        Impl := Comp.AddSchImplementation;
        if (Impl <> nil) then
        begin
            Impl.ModelName := FootprintName;
            Impl.ModelType := 'PCBLIB';
            Impl.IsCurrent := True;
            Impl.UseComponentLibrary := True;
        end;
    end;
end;

procedure SetCompParamAt(Comp: ISch_Component; PName, PVal: String; Visible: Boolean;
                         OffsetXMils, OffsetYMils: Integer);
var
    Iter   : ISch_Iterator;
    Param  : ISch_Parameter;
    Exists : Boolean;
begin
    if (Comp = nil) or (PName = '') then Exit;
    Exists := False;
    Iter := Comp.SchIterator_Create;
    Iter.AddFilter_ObjectSet(MkSet(eParameter));
    Param := Iter.FirstSchObject;
    while (Param <> nil) do
    begin
        if (UpperCase(Param.Name) = UpperCase(PName)) then
        begin
            Param.Text := PVal;
            Param.IsHidden := not Visible;
            if Visible then
            begin
                Param.Autoposition := False;
                Param.Location := Point(Comp.Location.X + MilsToCoord(OffsetXMils),
                                        Comp.Location.Y + MilsToCoord(OffsetYMils));
            end;
            Exists := True;
        end;
        Param := Iter.NextSchObject;
    end;
    Comp.SchIterator_Destroy(Iter);

    if not Exists then
    begin
        Param := SchServer.SchObjectFactory(eParameter, eCreate_Default);
        if (Param <> nil) then
        begin
            Param.Name := PName;
            Param.Text := PVal;
            Param.ParamType := eParameterType_String;
            Param.ReadOnlyState := eReadOnly_None;
            Param.IsHidden := not Visible;
            Param.ShowName := False;
            Param.Autoposition := False;
            Param.Location := Point(Comp.Location.X + MilsToCoord(OffsetXMils),
                                    Comp.Location.Y + MilsToCoord(OffsetYMils));
            Comp.AddSchObject(Param);
            SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast,
                SCHM_PrimitiveRegistration, Param.I_ObjectAddress);
        end;
    end;
end;

procedure SetCompParam(Comp: ISch_Component; PName, PVal: String; Visible: Boolean);
begin
    SetCompParamAt(Comp, PName, PVal, Visible, 0, -150);
end;

function BeginLibSymbol(LibDoc: ISch_Lib; SymName, DefDesig, Desc, Footprint: String): ISch_Component;
var
    Comp : ISch_Component;
begin
    Result := nil;
    SchServer.ProcessControl.PreProcess(LibDoc, '');
    Comp := SchServer.SchObjectFactory(eSchComponent, eCreate_Default);
    if (Comp = nil) then
    begin
        SchServer.ProcessControl.PostProcess(LibDoc, '');
        Exit;
    end;
    Comp.CurrentPartID := 1;
    Comp.DisplayMode := 0;
    Comp.PartCount := 1;
    Comp.LibReference := SymName;
    Comp.Designator.Text := DefDesig;
    Comp.ComponentDescription := Desc;
    Comp.Comment.Text := SymName;
    Comp.Comment.IsHidden := False;
    if (Footprint <> '') then
        SetCompFootprint(Comp, Footprint);
    Result := Comp;
end;

procedure FinishLibSymbolEx(LibDoc: ISch_Lib; Comp: ISch_Component;
                            DesigXMils, DesigYMils, CommentXMils, CommentYMils: Integer);
begin
    if (Comp = nil) then Exit;
    Comp.Designator.Autoposition := False;
    Comp.Designator.Location := Point(MilsToCoord(DesigXMils), MilsToCoord(DesigYMils));
    Comp.Comment.Autoposition := False;
    Comp.Comment.Location := Point(MilsToCoord(CommentXMils), MilsToCoord(CommentYMils));
    LibDoc.AddSchComponent(Comp);
    SchServer.RobotManager.SendMessage(LibDoc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, Comp.I_ObjectAddress);
    SchServer.ProcessControl.PostProcess(LibDoc, '');
    LibDoc.CurrentSchComponent := Comp;
    LibDoc.GraphicallyInvalidate;
    LogLine('Created symbol: ' + Comp.LibReference);
end;

procedure FinishLibSymbol(LibDoc: ISch_Lib; Comp: ISch_Component; DesigXMils, DesigYMils: Integer);
begin
    FinishLibSymbolEx(LibDoc, Comp, DesigXMils, DesigYMils, DesigXMils, DesigYMils - 120);
end;

function FindLibSymbol(LibDoc: ISch_Lib; SymName: String): ISch_Component;
var
    Iter : ISch_Iterator;
    Comp : ISch_Component;
begin
    Result := nil;
    Iter := LibDoc.SchLibIterator_Create;
    Iter.AddFilter_ObjectSet(MkSet(eSchComponent));
    Comp := Iter.FirstSchObject;
    while (Comp <> nil) do
    begin
        if (UpperCase(Comp.LibReference) = UpperCase(SymName)) then
        begin
            Result := Comp;
            Break;
        end;
        Comp := Iter.NextSchObject;
    end;
    LibDoc.SchIterator_Destroy(Iter);
end;

function ReplicateLibSymbol(Comp: ISch_Component): ISch_Component;
var
    Iter       : ISch_Iterator;
    Obj        : ISch_GraphicalObject;
    Have, Want : Integer;
begin
    Result := Comp.Replicate;
    Want := 0;
    Iter := Comp.SchIterator_Create;
    Obj := Iter.FirstSchObject;
    while (Obj <> nil) do
    begin
        Want := Want + 1;
        Obj := Iter.NextSchObject;
    end;
    Comp.SchIterator_Destroy(Iter);

    Have := 0;
    Iter := Result.SchIterator_Create;
    Obj := Iter.FirstSchObject;
    while (Obj <> nil) do
    begin
        Have := Have + 1;
        Obj := Iter.NextSchObject;
    end;
    Result.SchIterator_Destroy(Iter);
    if (Have >= Want) then Exit;

    Iter := Comp.SchIterator_Create;
    Obj := Iter.FirstSchObject;
    while (Obj <> nil) do
    begin
        if (Obj.Container <> nil) and (Obj.Container.ObjectId <> eSchComponent) then
            Result.AddSchObject(Obj.Replicate);
        Obj := Iter.NextSchObject;
    end;
    Comp.SchIterator_Destroy(Iter);
end;

{..............................................................................}
{ 17 Schematic Symbol Builders                                                 }
{..............................................................................}

procedure BuildLib_nRF54L15(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'nRF54L15-QFAA', 'U?',
        'Nordic nRF54L15-QFAA QFN-48 6x6mm BLE 5.4 / 802.15.4 SoC (48 pins + EPAD 49)',
        'QFN-48-1EP_6x6mm_P0.4mm_EP4.6x4.6mm');
    if (C = nil) then Exit;

    AddLibRect(C, -900, -1600, 900, 1600, True);

    // Left Side (27 pins, X = -900, eRotate180, hot end = -1100)
    // VDD group
    AddLibPin(C, '10', 'VDD', eElectricPower, eRotate180, -900, 1500, 200, True, True);
    AddLibPin(C, '22', 'VDD', eElectricPower, eRotate180, -900, 1400, 200, True, True);
    AddLibPin(C, '36', 'VDD', eElectricPower, eRotate180, -900, 1300, 200, True, True);
    AddLibPin(C, '47', 'VDD', eElectricPower, eRotate180, -900, 1200, 200, True, True);
    AddLibPin(C, '48', 'VDD', eElectricPower, eRotate180, -900, 1100, 200, True, True);
    // Port P1 (15 pins)
    AddLibPin(C, '1',  'P1.00/XL1',  eElectricIO, eRotate180, -900,  900, 200, True, True);
    AddLibPin(C, '2',  'P1.01/XL2',  eElectricIO, eRotate180, -900,  800, 200, True, True);
    AddLibPin(C, '3',  'P1.02/NFC1', eElectricIO, eRotate180, -900,  700, 200, True, True);
    AddLibPin(C, '4',  'P1.03/NFC2', eElectricIO, eRotate180, -900,  600, 200, True, True);
    AddLibPin(C, '5',  'P1.04/AIN0', eElectricIO, eRotate180, -900,  500, 200, True, True);
    AddLibPin(C, '6',  'P1.05/AIN1', eElectricIO, eRotate180, -900,  400, 200, True, True);
    AddLibPin(C, '7',  'P1.06/AIN2', eElectricIO, eRotate180, -900,  300, 200, True, True);
    AddLibPin(C, '8',  'P1.07/AIN3', eElectricIO, eRotate180, -900,  200, 200, True, True);
    AddLibPin(C, '9',  'P1.08',      eElectricIO, eRotate180, -900,  100, 200, True, True);
    AddLibPin(C, '37', 'P1.09',      eElectricIO, eRotate180, -900,    0, 200, True, True);
    AddLibPin(C, '38', 'P1.10',      eElectricIO, eRotate180, -900, -100, 200, True, True);
    AddLibPin(C, '39', 'P1.11',      eElectricIO, eRotate180, -900, -200, 200, True, True);
    AddLibPin(C, '40', 'P1.12',      eElectricIO, eRotate180, -900, -300, 200, True, True);
    AddLibPin(C, '41', 'P1.13',      eElectricIO, eRotate180, -900, -400, 200, True, True);
    AddLibPin(C, '42', 'P1.14',      eElectricIO, eRotate180, -900, -500, 200, True, True);
    // HFXO 32 MHz
    AddLibPin(C, '34', 'XC1', eElectricPassive, eRotate180, -900, -700, 200, True, True);
    AddLibPin(C, '35', 'XC2', eElectricPassive, eRotate180, -900, -800, 200, True, True);
    // SWD & nRESET (Pin 30 strictly named nRESET)
    AddLibPin(C, '25', 'SWDIO',  eElectricIO,    eRotate180, -900, -1000, 200, True, True);
    AddLibPin(C, '26', 'SWDCLK', eElectricInput, eRotate180, -900, -1100, 200, True, True);
    AddLibPin(C, '30', 'nRESET', eElectricPassive, eRotate180, -900, -1200, 200, True, True);
    // Ground (VSS + EPAD)
    AddLibPin(C, '44', 'VSS', eElectricPower, eRotate180, -900, -1400, 200, True, True);
    AddLibPin(C, '49', 'VSS', eElectricPower, eRotate180, -900, -1500, 200, True, True);

    // Right Side (22 pins, X = 900, eRotate0, hot end = 1100)
    // DC/DC & Internal Regulators
    AddLibPin(C, '46', 'DCC',   eElectricOutput,  eRotate0, 900, 1500, 200, True, True);
    AddLibPin(C, '45', 'DECD',  eElectricPassive, eRotate0, 900, 1400, 200, True, True);
    AddLibPin(C, '43', 'DECA',  eElectricPassive, eRotate0, 900, 1300, 200, True, True);
    AddLibPin(C, '33', 'DECRF', eElectricPassive, eRotate0, 900, 1200, 200, True, True);
    // RF 2.4 GHz
    AddLibPin(C, '31', 'ANT',    eElectricIO,    eRotate0, 900, 1000, 200, True, True);
    AddLibPin(C, '32', 'VSS_PA', eElectricPower, eRotate0, 900,  900, 200, True, True);
    // Port P0 (LP domain, 5 pins)
    AddLibPin(C, '23', 'P0.00', eElectricIO, eRotate0, 900, 700, 200, True, True);
    AddLibPin(C, '24', 'P0.01', eElectricIO, eRotate0, 900, 600, 200, True, True);
    AddLibPin(C, '27', 'P0.02', eElectricIO, eRotate0, 900, 500, 200, True, True);
    AddLibPin(C, '28', 'P0.03', eElectricIO, eRotate0, 900, 400, 200, True, True);
    AddLibPin(C, '29', 'P0.04', eElectricIO, eRotate0, 900, 300, 200, True, True);
    // Port P2 (MCU domain, 11 pins)
    AddLibPin(C, '11', 'P2.00', eElectricIO, eRotate0, 900,  100, 200, True, True);
    AddLibPin(C, '12', 'P2.01', eElectricIO, eRotate0, 900,    0, 200, True, True);
    AddLibPin(C, '13', 'P2.02', eElectricIO, eRotate0, 900, -100, 200, True, True);
    AddLibPin(C, '14', 'P2.03', eElectricIO, eRotate0, 900, -200, 200, True, True);
    AddLibPin(C, '15', 'P2.04', eElectricIO, eRotate0, 900, -300, 200, True, True);
    AddLibPin(C, '16', 'P2.05', eElectricIO, eRotate0, 900, -400, 200, True, True);
    AddLibPin(C, '17', 'P2.06', eElectricIO, eRotate0, 900, -500, 200, True, True);
    AddLibPin(C, '18', 'P2.07', eElectricIO, eRotate0, 900, -600, 200, True, True);
    AddLibPin(C, '19', 'P2.08', eElectricIO, eRotate0, 900, -700, 200, True, True);
    AddLibPin(C, '20', 'P2.09', eElectricIO, eRotate0, 900, -800, 200, True, True);
    AddLibPin(C, '21', 'P2.10', eElectricIO, eRotate0, 900, -900, 200, True, True);

    FinishLibSymbol(LibDoc, C, -900, 1800);
end;

procedure BuildLib_BME280(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'BME280', 'U?',
        'Bosch BME280 Combined Humidity/Pressure/Temperature Sensor LGA-8',
        'Bosch_LGA-8_2.5x2.5mm_P0.65mm');
    if (C = nil) then Exit;

    AddLibRect(C, -500, -500, 500, 500, True);
    AddLibPin(C, '8', 'VDD',   eElectricPower, eRotate180, -500,  300, 200, True, True);
    AddLibPin(C, '6', 'VDDIO', eElectricPower, eRotate180, -500,  100, 200, True, True);
    AddLibPin(C, '2', 'CSB',   eElectricInput, eRotate180, -500, -100, 200, True, True);
    AddLibPin(C, '1', 'GND',   eElectricPower, eRotate180, -500, -300, 200, True, True);

    AddLibPin(C, '4', 'SCK', eElectricInput, eRotate0, 500,  300, 200, True, True);
    AddLibPin(C, '3', 'SDI', eElectricIO,    eRotate0, 500,  100, 200, True, True);
    AddLibPin(C, '5', 'SDO', eElectricInput, eRotate0, 500, -100, 200, True, True);
    AddLibPin(C, '7', 'GND', eElectricPower, eRotate0, 500, -300, 200, True, True);

    FinishLibSymbol(LibDoc, C, -500, 700);
end;

procedure BuildLib_TPS7A0230(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'TPS7A0230PDBVR', 'U?',
        'TI TPS7A0230PDBVR 3.0V 200mA Ultra-Low Iq 25nA LDO SOT-23-5',
        'SOT-23-5');
    if (C = nil) then Exit;

    AddLibRect(C, -400, -300, 400, 300, True);
    AddLibPin(C, '1', 'IN',  eElectricPower, eRotate180, -400,  200, 200, True, True);
    AddLibPin(C, '3', 'EN',  eElectricInput, eRotate180, -400,    0, 200, True, True);
    AddLibPin(C, '2', 'GND', eElectricPower, eRotate180, -400, -200, 200, True, True);

    AddLibPin(C, '5', 'OUT', eElectricPower,   eRotate0, 400,  200, 200, True, True);
    AddLibPin(C, '4', 'NC',  eElectricPassive, eRotate0, 400, -200, 200, True, True);

    FinishLibSymbol(LibDoc, C, -400, 500);
end;

procedure BuildLib_2450AT18A100(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, '2450AT18A100', 'E?',
        'Johanson 2450AT18A100 (2450AT18A0100001E) 2.4GHz Ceramic Chip Antenna 1206',
        'ANT_Johanson_2450AT18A100_1206');
    if (C = nil) then Exit;

    AddLibRect(C, -300, -200, 300, 200, True);
    AddLibLine(C, -200, 0, 0, 120, eSmall);
    AddLibLine(C, 0, 120, 0, -120, eSmall);
    AddLibLine(C, 0, -120, 200, 0, eSmall);
    AddLibPin(C, '1', 'FEED', eElectricPassive, eRotate180, -300, 0, 200, True, True);
    AddLibPin(C, '2', 'NC',   eElectricPassive, eRotate0,    300, 0, 200, True, True);

    FinishLibSymbol(LibDoc, C, -300, 400);
end;

procedure BuildLib_TC2030(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'TC2030-CTX', 'J?',
        'Tag-Connect TC2030-CTX 6-Pin SWD Plug-of-Nails Footprint',
        'Tag-Connect_TC2030-IDC-FP_2x03_P1.27mm_Vertical');
    if (C = nil) then Exit;

    AddLibRect(C, -400, -400, 400, 300, True);
    AddLibPin(C, '1', 'VDD',    eElectricPower,   eRotate180, -400,  200, 200, True, True);
    AddLibPin(C, '2', 'SWDIO',  eElectricIO,      eRotate180, -400,  100, 200, True, True);
    AddLibPin(C, '3', 'nRESET', eElectricPassive, eRotate180, -400,    0, 200, True, True);
    AddLibPin(C, '4', 'SWDCLK', eElectricOutput,  eRotate180, -400, -100, 200, True, True);
    AddLibPin(C, '5', 'GND',    eElectricPower,   eRotate180, -400, -200, 200, True, True);
    AddLibPin(C, '6', 'NC',     eElectricPassive, eRotate180, -400, -300, 200, True, True);

    FinishLibSymbol(LibDoc, C, -400, 500);
end;

procedure BuildLib_JST_SH_2P(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'JST_SH_2P', 'J?',
        'JST SH 2-Pin Horizontal Li-Po Battery Connector (SM02B-SRSS-TB)',
        'JST_SH_SM02B-SRSS-TB_1x02-1MP_P1.00mm_Horizontal');
    if (C = nil) then Exit;

    AddLibRect(C, -300, -200, 200, 200, True);
    AddLibPin(C, '1', '+', eElectricPassive, eRotate0, 200,  100, 200, True, True);
    AddLibPin(C, '2', '-', eElectricPassive, eRotate0, 200, -100, 200, True, True);

    FinishLibSymbol(LibDoc, C, -300, 400);
end;

procedure BuildLib_XTAL_4P_GND(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'XTAL_4P_GND', 'Y?',
        '4-Pin SMD Crystal with 2 GND Shield Pads (2016)',
        'Crystal_SMD_2016-4Pin_2.0x1.6mm');
    if (C = nil) then Exit;

    AddLibRect(C, -300, -300, 300, 300, True);
    AddLibRect(C, -60, 20, 60, 180, False);
    AddLibLine(C, -110, 20, -110, 180, eSmall);
    AddLibLine(C, 110, 20, 110, 180, eSmall);
    AddLibPin(C, '1', 'X1',  eElectricPassive, eRotate180, -300,  100, 200, True, True);
    AddLibPin(C, '2', 'GND', eElectricPassive, eRotate180, -300, -100, 200, True, True);
    AddLibPin(C, '3', 'X2',  eElectricPassive, eRotate0,    300,  100, 200, True, True);
    AddLibPin(C, '4', 'GND', eElectricPassive, eRotate0,    300, -100, 200, True, True);

    FinishLibSymbol(LibDoc, C, -300, 500);
end;

procedure BuildLib_XTAL_2P(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'XTAL_2P', 'Y?',
        '2-Pin 32.768 kHz SMD Crystal (2012)',
        'Crystal_SMD_2012-2Pin_2.0x1.2mm');
    if (C = nil) then Exit;

    AddLibRect(C, -200, -150, 200, 150, False);
    AddLibRect(C, -50, -80, 50, 80, False);
    AddLibLine(C, -90, -80, -90, 80, eSmall);
    AddLibLine(C, 90, -80, 90, 80, eSmall);
    AddLibPin(C, '1', 'X1', eElectricPassive, eRotate180, -200, 0, 200, False, True);
    AddLibPin(C, '2', 'X2', eElectricPassive, eRotate0,    200, 0, 200, False, True);

    FinishLibSymbol(LibDoc, C, -200, 350);
end;

procedure BuildLib_SW_SPST(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'SW_SPST', 'SW?',
        'Omron B3U-1000P SPST Tactile Reset Switch',
        'SW_SPST_Omron_B3U-1000P');
    if (C = nil) then Exit;

    AddLibLine(C, -200, 0, -100, 0, eSmall);
    AddLibLine(C, 100, 0, 200, 0, eSmall);
    AddLibLine(C, -100, 0, 90, 90, eMedium);
    AddLibArc(C, -100, 0, 20, 0, 360);
    AddLibArc(C, 100, 0, 20, 0, 360);
    AddLibPin(C, '1', '1', eElectricPassive, eRotate180, -200, 0, 200, False, True);
    AddLibPin(C, '2', '2', eElectricPassive, eRotate0,    200, 0, 200, False, True);

    FinishLibSymbol(LibDoc, C, -200, 250);
end;

procedure BuildLib_PMOS_SOT23(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'PMOS_SOT23', 'Q?',
        'DMG2305UX-7 P-Channel MOSFET SOT-23 Reverse Polarity Protection',
        'SOT-23');
    if (C = nil) then Exit;

    AddLibArc(C, 0, 0, 170, 0, 360);
    // Gate bar and channel bars
    AddLibLine(C, -100, -100, 100, -100, eMedium);
    AddLibLine(C, -100, -50, 100, -50, eSmall);
    AddLibLine(C, 0, -200, 0, -100, eSmall);
    AddLibLine(C, -200, 0, -100, 0, eSmall);
    AddLibLine(C, -100, 0, -100, -50, eSmall);
    AddLibLine(C, 100, -50, 100, 0, eSmall);
    AddLibLine(C, 100, 0, 200, 0, eSmall);
    AddLibLine(C, 0, -50, 0, 0, eSmall);
    AddLibLine(C, 0, 0, 100, 0, eSmall);

    AddLibPin(C, '1', 'G', eElectricPassive, eRotate270,    0, -200, 200, True, True);
    AddLibPin(C, '2', 'S', eElectricPassive, eRotate0,    200,    0, 200, True, True);
    AddLibPin(C, '3', 'D', eElectricPassive, eRotate180, -200,    0, 200, True, True);

    FinishLibSymbol(LibDoc, C, -200, 350);
end;

procedure BuildLib_TVS_SOD523(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'TVS_SOD523', 'D?',
        'ESD5Z5.0T1G 5.0V Bidirectional/Unidirectional TVS Diode SOD-523',
        'D_SOD-523');
    if (C = nil) then Exit;

    AddLibPolygon(C, True, 80, 80, 80, -80, -60, 0);
    AddLibLine(C, -60, -80, -60, 80, eMedium);
    AddLibLine(C, -90, -80, -60, -80, eSmall);
    AddLibLine(C, -60, 80, -30, 80, eSmall);
    AddLibLine(C, -100, 0, 100, 0, eSmall);
    AddLibPin(C, '1', 'K', eElectricPassive, eRotate180, -100, 0, 200, False, True);
    AddLibPin(C, '2', 'A', eElectricPassive, eRotate0,    100, 0, 200, False, True);

    FinishLibSymbolEx(LibDoc, C, -150, 200, -150, -240);
end;

procedure BuildLib_LED(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'LED', 'D?',
        '0603 Green Status LED (Pin 2=Anode, Pin 1=Cathode)',
        'LED_0603_1608Metric');
    if (C = nil) then Exit;

    AddLibPolygon(C, True, -70, 80, -70, -80, 70, 0);
    AddLibLine(C, 70, -80, 70, 80, eMedium);
    AddLibLine(C, -100, 0, 100, 0, eSmall);
    AddLibLine(C, 10, 110, 70, 170, eSmall);
    AddLibLine(C, 60, 90, 120, 150, eSmall);
    AddLibPin(C, '2', 'A', eElectricPassive, eRotate180, -100, 0, 200, False, True);
    AddLibPin(C, '1', 'K', eElectricPassive, eRotate0,    100, 0, 200, False, True);

    FinishLibSymbol(LibDoc, C, -150, 300);
end;

procedure BuildLib_TP(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'TP', 'TP?',
        '1.0 mm SMD Test Point Pad',
        'TestPoint_Pad_D1.0mm');
    if (C = nil) then Exit;

    AddLibArc(C, 0, 0, 80, 0, 360);
    AddLibLine(C, -100, 0, -80, 0, eSmall);
    AddLibPin(C, '1', '1', eElectricPassive, eRotate180, -100, 0, 200, False, True);

    FinishLibSymbol(LibDoc, C, -100, 250);
end;

procedure BuildLib_R(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'R', 'R?',
        'Thick Film Chip Resistor',
        'R_0402_1005Metric');
    if (C = nil) then Exit;

    AddLibRect(C, -100, -45, 100, 45, True);
    AddLibPin(C, '1', '1', eElectricPassive, eRotate180, -100, 0, 200, False, True);
    AddLibPin(C, '2', '2', eElectricPassive, eRotate0,    100, 0, 200, False, True);

    FinishLibSymbolEx(LibDoc, C, -120, 160, -120, -200);
end;

procedure BuildLib_C(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'C', 'C?',
        'MLCC Ceramic Capacitor',
        'C_0402_1005Metric');
    if (C = nil) then Exit;

    AddLibLine(C, -100, 0, -25, 0, eSmall);
    AddLibLine(C, 25, 0, 100, 0, eSmall);
    AddLibLine(C, -25, -80, -25, 80, eMedium);
    AddLibLine(C, 25, -80, 25, 80, eMedium);
    AddLibPin(C, '1', '1', eElectricPassive, eRotate180, -100, 0, 200, False, True);
    AddLibPin(C, '2', '2', eElectricPassive, eRotate0,    100, 0, 200, False, True);

    // Rotated eRotate270 on sheet: (x, y) -> (y, -x), placing Designator (+140,+60) cleanly above Comment (+140,-60)
    FinishLibSymbolEx(LibDoc, C, -60, 140, 60, 140);
end;

procedure BuildLib_L(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'L', 'L?',
        'Chip Inductor',
        'L_0402_1005Metric');
    if (C = nil) then Exit;

    AddLibArc(C, -75, 0, 25, 0, 180);
    AddLibArc(C, -25, 0, 25, 0, 180);
    AddLibArc(C,  25, 0, 25, 0, 180);
    AddLibArc(C,  75, 0, 25, 0, 180);
    AddLibPin(C, '1', '1', eElectricPassive, eRotate180, -100, 0, 200, False, True);
    AddLibPin(C, '2', '2', eElectricPassive, eRotate0,    100, 0, 200, False, True);

    FinishLibSymbolEx(LibDoc, C, -120, 160, -120, -200);
end;

procedure BuildLib_FB(LibDoc: ISch_Lib);
var
    C : ISch_Component;
begin
    C := BeginLibSymbol(LibDoc, 'FB', 'FB?',
        'Ferrite Bead 0402',
        'L_0402_1005Metric');
    if (C = nil) then Exit;

    AddLibRect(C, -100, -45, 100, 45, False);
    AddLibLine(C, -100, -45, 100, 45, eSmall);
    AddLibPin(C, '1', '1', eElectricPassive, eRotate180, -100, 0, 200, False, True);
    AddLibPin(C, '2', '2', eElectricPassive, eRotate0,    100, 0, 200, False, True);

    FinishLibSymbolEx(LibDoc, C, -120, 160, -120, -200);
end;

procedure CreateAllSymbols(LibDoc: ISch_Lib);
var
    DefaultComp : ISch_Component;
begin
    // Remove default empty Component_1 created by DM_CreateNewDocument('SCHLIB') if present
    DefaultComp := FindLibSymbol(LibDoc, 'Component_1');

    BuildLib_nRF54L15(LibDoc);
    BuildLib_BME280(LibDoc);
    BuildLib_TPS7A0230(LibDoc);
    BuildLib_2450AT18A100(LibDoc);
    BuildLib_TC2030(LibDoc);
    BuildLib_JST_SH_2P(LibDoc);
    BuildLib_XTAL_4P_GND(LibDoc);
    BuildLib_XTAL_2P(LibDoc);
    BuildLib_SW_SPST(LibDoc);
    BuildLib_PMOS_SOT23(LibDoc);
    BuildLib_TVS_SOD523(LibDoc);
    BuildLib_LED(LibDoc);
    BuildLib_TP(LibDoc);
    BuildLib_R(LibDoc);
    BuildLib_C(LibDoc);
    BuildLib_L(LibDoc);
    BuildLib_FB(LibDoc);

    if (DefaultComp <> nil) then
    begin
        SchServer.ProcessControl.PreProcess(LibDoc, '');
        LibDoc.RemoveSchComponent(DefaultComp);
        SchServer.ProcessControl.PostProcess(LibDoc, '');
        LibDoc.GraphicallyInvalidate;
    end;
end;

{..............................................................................}
{ Schematic Placement, Wiring & Annotation Helpers                             }
{..............................................................................}

procedure GetPlacedPinHotXY(Comp: ISch_Component; PinDesig: String;
                            var HotX: Integer; var HotY: Integer);
var
    Iter   : ISch_Iterator;
    Pin    : ISch_Pin;
    PinLen : Integer;
begin
    HotX := 0;
    HotY := 0;
    if (Comp = nil) then Exit;
    Iter := Comp.SchIterator_Create;
    Iter.AddFilter_ObjectSet(MkSet(ePin));
    Pin := Iter.FirstSchObject;
    while (Pin <> nil) do
    begin
        if (Pin.Designator = PinDesig) then
        begin
            HotX := Pin.Location.X;
            HotY := Pin.Location.Y;
            PinLen := Pin.PinLength;
            if      (Pin.Orientation = eRotate0)   then HotX := HotX + PinLen
            else if (Pin.Orientation = eRotate90)  then HotY := HotY + PinLen
            else if (Pin.Orientation = eRotate180) then HotX := HotX - PinLen
            else if (Pin.Orientation = eRotate270) then HotY := HotY - PinLen;
            Comp.SchIterator_Destroy(Iter);
            Exit;
        end;
        Pin := Iter.NextSchObject;
    end;
    Comp.SchIterator_Destroy(Iter);
    LogLine('WARNING: Pin ' + PinDesig + ' not found on ' + Comp.Designator.Text);
end;

procedure DrawWireCoord(Doc: ISch_Document; X1, Y1, X2, Y2: Integer);
var
    W : ISch_Wire;
begin
    if (X1 = X2) and (Y1 = Y2) then Exit;
    W := SchServer.SchObjectFactory(eWire, eCreate_GlobalCopy);
    if (W = nil) then Exit;
    W.Location := Point(X1, Y1);
    W.InsertVertex := 1;
    W.SetState_Vertex(1, Point(X1, Y1));
    W.InsertVertex := 2;
    W.SetState_Vertex(2, Point(X2, Y2));
    Doc.RegisterSchObjectInContainer(W);
    SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, W.I_ObjectAddress);
end;

procedure DrawWireMils(Doc: ISch_Document; X1Mils, Y1Mils, X2Mils, Y2Mils: Integer);
begin
    DrawWireCoord(Doc, MilsToCoord(X1Mils), MilsToCoord(Y1Mils),
                       MilsToCoord(X2Mils), MilsToCoord(Y2Mils));
end;

procedure DrawJunctionCoord(Doc: ISch_Document; X, Y: Integer);
var
    J : ISch_Junction;
begin
    J := SchServer.SchObjectFactory(eJunction, eCreate_GlobalCopy);
    if (J = nil) then Exit;
    J.Location := Point(X, Y);
    Doc.RegisterSchObjectInContainer(J);
    SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, J.I_ObjectAddress);
end;

procedure DrawJunctionMils(Doc: ISch_Document; XMils, YMils: Integer);
begin
    DrawJunctionCoord(Doc, MilsToCoord(XMils), MilsToCoord(YMils));
end;

procedure DrawNetLabelCoord(Doc: ISch_Document; X, Y: Integer;
                          Orient: TRotationBy90; NetName: String);
var
    NL : ISch_NetLabel;
begin
    NL := SchServer.SchObjectFactory(eNetLabel, eCreate_GlobalCopy);
    if (NL = nil) then Exit;
    NL.Location := Point(X, Y);
    NL.Orientation := Orient;
    NL.Text := NetName;
    Doc.RegisterSchObjectInContainer(NL);
    SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, NL.I_ObjectAddress);
end;

procedure DrawNetLabelMils(Doc: ISch_Document; XMils, YMils: Integer;
                         Orient: TRotationBy90; NetName: String);
begin
    DrawNetLabelCoord(Doc, MilsToCoord(XMils), MilsToCoord(YMils), Orient, NetName);
end;

procedure DrawPowerPortCoord(Doc: ISch_Document; X, Y: Integer;
                           Orient: TRotationBy90; Style: TPowerObjectStyle;
                           NetName: String);
var
    P : ISch_PowerObject;
begin
    P := SchServer.SchObjectFactory(ePowerObject, eCreate_GlobalCopy);
    if (P = nil) then Exit;
    P.Location := Point(X, Y);
    P.Orientation := Orient;
    P.Style := Style;
    P.ShowNetName := True;
    P.Text := NetName;
    Doc.RegisterSchObjectInContainer(P);
    SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, P.I_ObjectAddress);
end;

procedure DrawPowerVDDMils(Doc: ISch_Document; XMils, YMils: Integer);
begin
    DrawPowerPortCoord(Doc, MilsToCoord(XMils), MilsToCoord(YMils),
                       eRotate90, ePowerBar, 'VDD');
end;

procedure DrawPowerGNDMils(Doc: ISch_Document; XMils, YMils: Integer);
begin
    DrawPowerPortCoord(Doc, MilsToCoord(XMils), MilsToCoord(YMils),
                       eRotate270, ePowerGndPower, 'GND');
end;

procedure DrawNoERCCoord(Doc: ISch_Document; X, Y: Integer);
var
    N : ISch_NoERC;
begin
    N := SchServer.SchObjectFactory(eNoERC, eCreate_GlobalCopy);
    if (N = nil) then Exit;
    N.Location := Point(X, Y);
    Doc.RegisterSchObjectInContainer(N);
    SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, N.I_ObjectAddress);
end;

procedure DrawNoERCOnPin(Doc: ISch_Document; Comp: ISch_Component; PinDesig: String);
var
    HX, HY : Integer;
begin
    GetPlacedPinHotXY(Comp, PinDesig, HX, HY);
    DrawNoERCCoord(Doc, HX, HY);
end;

procedure DrawBlockBox(Doc: ISch_Document; X1Mils, Y1Mils, X2Mils, Y2Mils: Integer;
                       Title: String);
var
    R : ISch_Rectangle;
    L : ISch_Label;
begin
    R := SchServer.SchObjectFactory(eRectangle, eCreate_Default);
    if (R <> nil) then
    begin
        R.LineWidth := eSmall;
        R.IsSolid := False;
        R.Color := COLOR_BOX_FG;
        R.Location := Point(MilsToCoord(X1Mils), MilsToCoord(Y1Mils));
        R.Corner := Point(MilsToCoord(X2Mils), MilsToCoord(Y2Mils));
        Doc.RegisterSchObjectInContainer(R);
        SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
            SCHM_PrimitiveRegistration, R.I_ObjectAddress);
    end;

    L := SchServer.SchObjectFactory(eLabel, eCreate_GlobalCopy);
    if (L <> nil) then
    begin
        L.Location := Point(MilsToCoord(X1Mils + 100), MilsToCoord(Y2Mils - 300));
        L.Text := Title;
        L.Color := COLOR_TITLE_FG;
        L.FontID := SchServer.FontManager.GetFontID(12, 0, False, False, False, False, 'Arial');
        Doc.RegisterSchObjectInContainer(L);
        SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast,
            SCHM_PrimitiveRegistration, L.I_ObjectAddress);
    end;
end;

function PlacePart(SchDoc: ISch_Document; LibDoc: ISch_Lib;
                   Desig, SymName, ValStr, FootStr, MfgStr, MPNStr, PkgStr, DNPStr: String;
                   XMils, YMils: Integer; Orient: TRotationBy90): ISch_Component;
var
    LibComp, Replica : ISch_Component;
begin
    Result := nil;
    LibComp := FindLibSymbol(LibDoc, SymName);
    if (LibComp = nil) then
    begin
        LogLine('ERROR: Symbol ' + SymName + ' not found in LibDoc for ' + Desig);
        Exit;
    end;

    Replica := ReplicateLibSymbol(LibComp);
    Replica.Designator.Text := Desig;
    Replica.DesignItemID := SymName;
    Replica.LibraryPath := OUT_SCHLIB;
    Replica.SourceLibraryName := ExtractFileName(OUT_SCHLIB);
    Replica.Comment.Text := ValStr;
    Replica.Comment.IsHidden := False;
    Replica.Orientation := Orient;

    SchDoc.RegisterSchObjectInContainer(Replica);
    SchServer.RobotManager.SendMessage(SchDoc.I_ObjectAddress, c_BroadCast,
        SCHM_PrimitiveRegistration, Replica.I_ObjectAddress);

    Replica.MoveByXY(MilsToCoord(XMils) - Replica.Location.X,
                     MilsToCoord(YMils) - Replica.Location.Y);

    SetCompFootprint(Replica, FootStr);
    SetCompParam(Replica, 'Manufacturer', MfgStr, False);
    SetCompParam(Replica, 'MPN',          MPNStr, False);
    SetCompParam(Replica, 'Package',      PkgStr, False);
    if (DNPStr <> '') then
    begin
        if (SymName = 'TC2030-CTX') then
            SetCompParamAt(Replica, 'DNP', DNPStr, True, -400, -520)
        else if (SymName = 'TP') then
            SetCompParamAt(Replica, 'DNP', DNPStr, True, 120, -60)
        else if (Orient = eRotate270) then
            SetCompParamAt(Replica, 'DNP', DNPStr, True, 140, -180)
        else
            SetCompParamAt(Replica, 'DNP', DNPStr, True, 0, -240);
    end;

    Result := Replica;
    LogLine('Placed ' + Desig + ' (' + SymName + ') at (' + IntToStr(XMils) + ', ' + IntToStr(YMils) + ')');
end;

{..............................................................................}
{ 6 Functional Block Builders                                                  }
{..............................................................................}

procedure BuildBlock1_PowerLDO(SchDoc: ISch_Document; LibDoc: ISch_Lib);
var
    J1, D1, Q1, FB2, C15, C16, U2, C17, C18, R4, R5, C14 : ISch_Component;
    PX, PY : Integer;
begin
    DrawBlockBox(SchDoc, 600, 6600, 7200, 11200, '1. Power & LDO');

    J1  := PlacePart(SchDoc, LibDoc, 'J1',  'JST_SH_2P',      'JST-SH 2-Pin',   'JST_SH_SM02B-SRSS-TB_1x02-1MP_P1.00mm_Horizontal', 'JST',                 'SM02B-SRSS-TB(LF)(SN)', 'SMD 1.0mm',          '',    1000, 9600, eRotate0);
    D1  := PlacePart(SchDoc, LibDoc, 'D1',  'TVS_SOD523',     'ESD5Z5.0T1G',    'D_SOD-523',                                       'onsemi',              'ESD5Z5.0T1G',           'SOD-523',            '',    1800, 9100, eRotate270);
    Q1  := PlacePart(SchDoc, LibDoc, 'Q1',  'PMOS_SOT23',     'DMG2305UX-7',    'SOT-23',                                          'Diodes Incorporated', 'DMG2305UX-7',           'SOT-23-3',           '',    2500, 9700, eRotate0);
    FB2 := PlacePart(SchDoc, LibDoc, 'FB2', 'FB',             '600R@100MHz',    'L_0402_1005Metric',                               'Murata',              'BLM15AG601SN1D',        '0402',               '',    3600, 9700, eRotate0);
    C15 := PlacePart(SchDoc, LibDoc, 'C15', 'C',              '10uF 10V X5R',   'C_0603_1608Metric',                               'Samsung',             'CL10A106KP8NNNC',       '0603',               '',    4100, 9100, eRotate270);
    C16 := PlacePart(SchDoc, LibDoc, 'C16', 'C',              '1.0uF 10V X5R',  'C_0402_1005Metric',                               'Samsung',             'CL05A105KP5NNNC',       '0402',               '',    4700, 9100, eRotate270);
    U2  := PlacePart(SchDoc, LibDoc, 'U2',  'TPS7A0230PDBVR', 'TPS7A0230PDBVR', 'SOT-23-5',                                        'Texas Instruments',   'TPS7A0230PDBVR',        'SOT-23-5',           '',    5700, 9500, eRotate0);
    C17 := PlacePart(SchDoc, LibDoc, 'C17', 'C',              '10uF 10V X5R',   'C_0603_1608Metric',                               'Samsung',             'CL10A106KP8NNNC',       '0603',               '',    6400, 9100, eRotate270);
    C18 := PlacePart(SchDoc, LibDoc, 'C18', 'C',              '1.0uF 10V X5R',  'C_0402_1005Metric',                               'Samsung',             'CL05A105KP5NNNC',       '0402',               '',    7000, 9100, eRotate270);
    R4  := PlacePart(SchDoc, LibDoc, 'R4',  'R',              '1.0M 1%',        'R_0402_1005Metric',                               'Yageo',               'RC0402FR-071ML',        '0402',               '',    3100, 8000, eRotate270);
    R5  := PlacePart(SchDoc, LibDoc, 'R5',  'R',              '470k 1%',        'R_0402_1005Metric',                               'Yageo',               'RC0402FR-07470KL',      '0402',               '',    3100, 7200, eRotate270);
    C14 := PlacePart(SchDoc, LibDoc, 'C14', 'C',              '100nF 16V X7R',  'C_0402_1005Metric',                               'Samsung',             'CL05B104KO5NNNC',       '0402',               '',    3800, 7200, eRotate270);

    // J1.1 -> VBAT_RAW -> D1.1 (K) & Q1.3 (D)
    GetPlacedPinHotXY(J1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(2100), PY);
    DrawNetLabelMils(SchDoc, 1500, 9700, eRotate0, 'VBAT_RAW');
    GetPlacedPinHotXY(D1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9700));
    DrawJunctionMils(SchDoc, 1800, 9700);
    GetPlacedPinHotXY(D1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8600));
    DrawPowerGNDMils(SchDoc, 1800, 8600);

    // J1.2 -> GND
    GetPlacedPinHotXY(J1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9200));
    DrawPowerGNDMils(SchDoc, 1400, 9200);

    // Q1.1 (G) -> GND
    GetPlacedPinHotXY(Q1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9000));
    DrawPowerGNDMils(SchDoc, 2500, 9000);

    // Q1.2 (S) -> VBAT_PROT -> FB2.1 & R4.1
    GetPlacedPinHotXY(Q1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(3300), PY);
    DrawNetLabelMils(SchDoc, 3000, 9700, eRotate0, 'VBAT_PROT');
    GetPlacedPinHotXY(R4, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9700));
    DrawJunctionMils(SchDoc, 3100, 9700);

    // FB2.2 -> VBAT_IN -> C15, C16, U2.1 (IN), U2.3 (EN)
    GetPlacedPinHotXY(FB2, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(5100), PY);
    DrawNetLabelMils(SchDoc, 4300, 9700, eRotate0, 'VBAT_IN');

    GetPlacedPinHotXY(C15, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9700));
    DrawJunctionMils(SchDoc, 4100, 9700);
    GetPlacedPinHotXY(C15, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8600));
    DrawPowerGNDMils(SchDoc, 4100, 8600);

    GetPlacedPinHotXY(C16, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9700));
    DrawJunctionMils(SchDoc, 4700, 9700);
    GetPlacedPinHotXY(C16, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8600));
    DrawPowerGNDMils(SchDoc, 4700, 8600);

    // U2.3 (EN) -> tied to VBAT_IN at X=4900
    GetPlacedPinHotXY(U2, '3', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(4900), PY);
    DrawWireMils(SchDoc, 4900, 9500, 4900, 9700);
    DrawJunctionMils(SchDoc, 4900, 9700);

    // U2.2 (GND) -> GND
    GetPlacedPinHotXY(U2, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8600));
    DrawPowerGNDMils(SchDoc, 5100, 8600);

    // U2.4 (NC) -> No ERC
    DrawNoERCOnPin(SchDoc, U2, '4');

    // U2.5 (OUT) -> VDD rail + C17 + C18
    GetPlacedPinHotXY(U2, '5', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(7000), PY);
    DrawWireMils(SchDoc, 6700, 9700, 6700, 10200);
    DrawJunctionMils(SchDoc, 6700, 9700);
    DrawPowerVDDMils(SchDoc, 6700, 10200);

    GetPlacedPinHotXY(C17, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9700));
    DrawJunctionMils(SchDoc, 6400, 9700);
    GetPlacedPinHotXY(C17, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8600));
    DrawPowerGNDMils(SchDoc, 6400, 8600);

    GetPlacedPinHotXY(C18, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9700));
    GetPlacedPinHotXY(C18, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8600));
    DrawPowerGNDMils(SchDoc, 7000, 8600);

    // Battery Voltage Divider (R4, R5, C14 -> VBAT_ADC)
    GetPlacedPinHotXY(R4, '2', PX, PY);
    GetPlacedPinHotXY(R5, '1', PX, PY);
    DrawWireMils(SchDoc, 3100, 7700, 3100, 7500);
    DrawWireMils(SchDoc, 3100, 7600, 4000, 7600);
    DrawJunctionMils(SchDoc, 3100, 7600);
    DrawNetLabelMils(SchDoc, 4000, 7600, eRotate0, 'VBAT_ADC');

    GetPlacedPinHotXY(R5, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(6800));
    DrawPowerGNDMils(SchDoc, 3100, 6800);

    GetPlacedPinHotXY(C14, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(7600));
    DrawJunctionMils(SchDoc, 3800, 7600);
    GetPlacedPinHotXY(C14, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(6800));
    DrawPowerGNDMils(SchDoc, 3800, 6800);
end;

procedure BuildBlock2_MCU(SchDoc: ISch_Document; LibDoc: ISch_Lib);
var
    U1, Y1, Y2, C_XL1, C_XL2 : ISch_Component;
    PX, PY, HX, HY : Integer;
    UnusedPins : Array[0..23] of String;
    i : Integer;
begin
    DrawBlockBox(SchDoc, 7600, 4800, 12600, 11200, '2. MCU Core & Clocks');

    U1    := PlacePart(SchDoc, LibDoc, 'U1',    'nRF54L15-QFAA', 'nRF54L15-QFAA',   'QFN-48-1EP_6x6mm_P0.4mm_EP4.6x4.6mm', 'Nordic Semiconductor', 'nRF54L15-QFAA-R',       'QFN-48 (6x6mm)',  '', 10200, 8000, eRotate0);
    Y2    := PlacePart(SchDoc, LibDoc, 'Y2',    'XTAL_2P',       '32.768kHz 9pF',   'Crystal_SMD_2012-2Pin_2.0x1.2mm',     'Abracon',              'ABS06-32.768KHZ-9-T',   'SMD 2012 2-Pin',  '',  8500, 5800, eRotate0);
    C_XL1 := PlacePart(SchDoc, LibDoc, 'C_XL1', 'C',             '15pF 50V C0G',    'C_0402_1005Metric',                   'Murata',               'GRM1555C1H150JA01D',    '0402',            '',  7900, 5300, eRotate270);
    C_XL2 := PlacePart(SchDoc, LibDoc, 'C_XL2', 'C',             '15pF 50V C0G',    'C_0402_1005Metric',                   'Murata',               'GRM1555C1H150JA01D',    '0402',            '',  9100, 5300, eRotate270);
    Y1    := PlacePart(SchDoc, LibDoc, 'Y1',    'XTAL_4P_GND',   '32MHz 8pF',       'Crystal_SMD_2016-4Pin_2.0x1.6mm',     'ECS Inc.',             'ECS-320-8-37B2-CKM-TR', 'SMD 2016 4-Pin',  '', 11000, 5600, eRotate0);

    // U1 VDD pins (10, 22, 36, 47, 48) -> vertical bus at X=8800 to VDD port
    DrawWireMils(SchDoc, 8800, 9100, 8800, 9900);
    DrawPowerVDDMils(SchDoc, 8800, 9900);
    GetPlacedPinHotXY(U1, '10', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8800), PY); DrawJunctionCoord(SchDoc, MilsToCoord(8800), PY);
    GetPlacedPinHotXY(U1, '22', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8800), PY); DrawJunctionCoord(SchDoc, MilsToCoord(8800), PY);
    GetPlacedPinHotXY(U1, '36', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8800), PY); DrawJunctionCoord(SchDoc, MilsToCoord(8800), PY);
    GetPlacedPinHotXY(U1, '47', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8800), PY); DrawJunctionCoord(SchDoc, MilsToCoord(8800), PY);
    GetPlacedPinHotXY(U1, '48', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8800), PY);

    // U1 VSS (44) & EPAD (49) -> GND at (8800, 6200)
    GetPlacedPinHotXY(U1, '44', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8800), PY);
    GetPlacedPinHotXY(U1, '49', HX, HY);
    DrawWireCoord(SchDoc, HX, HY, MilsToCoord(8800), HY);
    DrawJunctionCoord(SchDoc, MilsToCoord(8800), HY);
    DrawWireCoord(SchDoc, MilsToCoord(8800), PY, MilsToCoord(8800), MilsToCoord(6200));
    DrawPowerGNDMils(SchDoc, 8800, 6200);

    // U1 VSS_PA (32) -> GND at (12200, 8700)
    GetPlacedPinHotXY(U1, '32', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(12200), PY);
    DrawWireCoord(SchDoc, MilsToCoord(12200), PY, MilsToCoord(12200), MilsToCoord(8700));
    DrawPowerGNDMils(SchDoc, 12200, 8700);

    // U1 Left Signal Stubs + Net Labels
    GetPlacedPinHotXY(U1, '1',  PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8500), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8500), PY, eRotate0, 'XL1');
    GetPlacedPinHotXY(U1, '2',  PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8500), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8500), PY, eRotate0, 'XL2');
    GetPlacedPinHotXY(U1, '5',  PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8400), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8400), PY, eRotate0, 'I2C_SCL');
    GetPlacedPinHotXY(U1, '6',  PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8400), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8400), PY, eRotate0, 'I2C_SDA');
    GetPlacedPinHotXY(U1, '7',  PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8400), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8400), PY, eRotate0, 'VBAT_ADC');
    GetPlacedPinHotXY(U1, '34', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8500), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8500), PY, eRotate0, 'XC1');
    GetPlacedPinHotXY(U1, '35', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8500), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8500), PY, eRotate0, 'XC2');
    GetPlacedPinHotXY(U1, '25', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8400), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8400), PY, eRotate0, 'SWDIO');
    GetPlacedPinHotXY(U1, '26', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8400), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8400), PY, eRotate0, 'SWDCLK');
    GetPlacedPinHotXY(U1, '30', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(8300), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(8300), PY, eRotate0, 'MCU_nRESET');

    // U1 Right Signal Stubs + Net Labels
    GetPlacedPinHotXY(U1, '46', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(11700), PY, eRotate0, 'DCC');
    GetPlacedPinHotXY(U1, '45', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(11700), PY, eRotate0, 'DECD');

    // DECA (43) & DECRF (33) tied together -> DEC_RF_A
    GetPlacedPinHotXY(U1, '43', PX, PY);
    GetPlacedPinHotXY(U1, '33', HX, HY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11800), PY);
    DrawWireCoord(SchDoc, HX, HY, MilsToCoord(11600), HY);
    DrawWireCoord(SchDoc, MilsToCoord(11600), HY, MilsToCoord(11600), PY);
    DrawJunctionCoord(SchDoc, MilsToCoord(11600), PY);
    DrawNetLabelCoord(SchDoc, MilsToCoord(11800), PY, eRotate0, 'DEC_RF_A');

    GetPlacedPinHotXY(U1, '31', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(11700), PY, eRotate0, 'RF_ANT_RAW');
    GetPlacedPinHotXY(U1, '23', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(11700), PY, eRotate0, 'UART_TX');
    GetPlacedPinHotXY(U1, '11', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(11700), PY, eRotate0, 'LED_STATUS');

    // All 24 unused GPIOs -> explicit No ERC markers
    UnusedPins[0]  := '3';  UnusedPins[1]  := '4';  UnusedPins[2]  := '8';  UnusedPins[3]  := '9';
    UnusedPins[4]  := '12'; UnusedPins[5]  := '13'; UnusedPins[6]  := '14'; UnusedPins[7]  := '15';
    UnusedPins[8]  := '16'; UnusedPins[9]  := '17'; UnusedPins[10] := '18'; UnusedPins[11] := '19';
    UnusedPins[12] := '20'; UnusedPins[13] := '21'; UnusedPins[14] := '24'; UnusedPins[15] := '27';
    UnusedPins[16] := '28'; UnusedPins[17] := '29'; UnusedPins[18] := '37'; UnusedPins[19] := '38';
    UnusedPins[20] := '39'; UnusedPins[21] := '40'; UnusedPins[22] := '41'; UnusedPins[23] := '42';
    for i := 0 to 23 do
        DrawNoERCOnPin(SchDoc, U1, UnusedPins[i]);

    // LFXO 32.768 kHz subcircuit (Y2, C_XL1, C_XL2)
    GetPlacedPinHotXY(Y2, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(7700), PY);
    DrawNetLabelMils(SchDoc, 7700, 5800, eRotate0, 'XL1');
    GetPlacedPinHotXY(C_XL1, '1', HX, HY);
    DrawWireCoord(SchDoc, HX, HY, HX, PY);
    DrawJunctionCoord(SchDoc, HX, PY);
    GetPlacedPinHotXY(C_XL1, '2', HX, HY);
    DrawWireCoord(SchDoc, HX, HY, HX, MilsToCoord(4900));
    DrawPowerGNDMils(SchDoc, 7900, 4900);

    GetPlacedPinHotXY(Y2, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(9300), PY);
    DrawNetLabelMils(SchDoc, 9300, 5800, eRotate0, 'XL2');
    GetPlacedPinHotXY(C_XL2, '1', HX, HY);
    DrawWireCoord(SchDoc, HX, HY, HX, PY);
    DrawJunctionCoord(SchDoc, HX, PY);
    GetPlacedPinHotXY(C_XL2, '2', HX, HY);
    DrawWireCoord(SchDoc, HX, HY, HX, MilsToCoord(4900));
    DrawPowerGNDMils(SchDoc, 9100, 4900);

    // HFXO 32 MHz subcircuit (Y1, internal load caps)
    GetPlacedPinHotXY(Y1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(10000), PY);
    DrawNetLabelCoord(SchDoc, MilsToCoord(10000), PY, eRotate0, 'XC1');

    GetPlacedPinHotXY(Y1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(10300), PY);
    DrawWireCoord(SchDoc, MilsToCoord(10300), PY, MilsToCoord(10300), MilsToCoord(5200));
    DrawPowerGNDMils(SchDoc, 10300, 5200);

    GetPlacedPinHotXY(Y1, '3', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11800), PY);
    DrawNetLabelCoord(SchDoc, MilsToCoord(11800), PY, eRotate0, 'XC2');

    GetPlacedPinHotXY(Y1, '4', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY);
    DrawWireCoord(SchDoc, MilsToCoord(11700), PY, MilsToCoord(11700), MilsToCoord(5200));
    DrawPowerGNDMils(SchDoc, 11700, 5200);
end;

procedure BuildBlock3_DCDC(SchDoc: ISch_Document; LibDoc: ISch_Lib);
var
    L1, C9, FB1, C6, C7, C8, C1, C2, C3, C4, C5 : ISch_Component;
    PX, PY : Integer;
begin
    DrawBlockBox(SchDoc, 600, 1200, 7200, 6200, '3. DC/DC & Decoupling');

    // DC/DC Buck & Internal Regulators (FB1 rotated eRotate180 so FB1.2=DECD, FB1.1=DEC_RF_A)
    L1  := PlacePart(SchDoc, LibDoc, 'L1',  'L',  '4.7uH',       'L_0603_1608Metric', 'Murata',  'LQM18PN4R7MFRL',  '0603', '', 1600, 5000, eRotate0);
    C9  := PlacePart(SchDoc, LibDoc, 'C9',  'C',  '2.2uF 10V X5R','C_0402_1005Metric','Samsung', 'CL05A225MP5NSNC', '0402', '', 2400, 4400, eRotate270);
    FB1 := PlacePart(SchDoc, LibDoc, 'FB1', 'FB', '120R@100MHz', 'L_0402_1005Metric', 'Murata',  'BLM15PD121SN1D',  '0402', '', 3300, 5000, eRotate180);
    C6  := PlacePart(SchDoc, LibDoc, 'C6',  'C',  '2.2uF 10V X5R','C_0402_1005Metric','Samsung', 'CL05A225MP5NSNC', '0402', '', 4200, 4400, eRotate270);
    C7  := PlacePart(SchDoc, LibDoc, 'C7',  'C',  '10nF 16V X7R', 'C_0402_1005Metric','Samsung', 'CL05B103KO5NNNC', '0402', '', 4900, 4400, eRotate270);
    C8  := PlacePart(SchDoc, LibDoc, 'C8',  'C',  '10nF 16V X7R', 'C_0402_1005Metric','Samsung', 'CL05B103KO5NNNC', '0402', '', 5600, 4400, eRotate270);

    // VDD Bulk + Per-Pin Decoupling
    C1  := PlacePart(SchDoc, LibDoc, 'C1',  'C',  '10uF 10V X5R', 'C_0603_1608Metric', 'Samsung', 'CL10A106KP8NNNC', '0603', '', 1400, 2400, eRotate270);
    C2  := PlacePart(SchDoc, LibDoc, 'C2',  'C',  '100nF 16V X7R','C_0402_1005Metric', 'Samsung', 'CL05B104KO5NNNC', '0402', '', 2400, 2400, eRotate270);
    C3  := PlacePart(SchDoc, LibDoc, 'C3',  'C',  '100nF 16V X7R','C_0402_1005Metric', 'Samsung', 'CL05B104KO5NNNC', '0402', '', 3400, 2400, eRotate270);
    C4  := PlacePart(SchDoc, LibDoc, 'C4',  'C',  '100nF 16V X7R','C_0402_1005Metric', 'Samsung', 'CL05B104KO5NNNC', '0402', '', 4400, 2400, eRotate270);
    C5  := PlacePart(SchDoc, LibDoc, 'C5',  'C',  '100nF 16V X7R','C_0402_1005Metric', 'Samsung', 'CL05B104KO5NNNC', '0402', '', 5400, 2400, eRotate270);

    // DCC -> L1 -> DECD -> FB1 -> DEC_RF_A
    GetPlacedPinHotXY(L1, '1', PX, PY);
    DrawWireCoord(SchDoc, MilsToCoord(900), PY, PX, PY);
    DrawNetLabelMils(SchDoc, 900, 5000, eRotate0, 'DCC');

    GetPlacedPinHotXY(L1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(3000), PY);
    DrawNetLabelMils(SchDoc, 2100, 5000, eRotate0, 'DECD');

    GetPlacedPinHotXY(C9, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(5000));
    DrawJunctionMils(SchDoc, 2400, 5000);
    GetPlacedPinHotXY(C9, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3900));
    DrawPowerGNDMils(SchDoc, 2400, 3900);

    GetPlacedPinHotXY(FB1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(5600), PY);
    DrawNetLabelMils(SchDoc, 3700, 5000, eRotate0, 'DEC_RF_A');

    GetPlacedPinHotXY(C6, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(5000)); DrawJunctionMils(SchDoc, 4200, 5000);
    GetPlacedPinHotXY(C6, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3900)); DrawPowerGNDMils(SchDoc, 4200, 3900);

    GetPlacedPinHotXY(C7, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(5000)); DrawJunctionMils(SchDoc, 4900, 5000);
    GetPlacedPinHotXY(C7, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3900)); DrawPowerGNDMils(SchDoc, 4900, 3900);

    GetPlacedPinHotXY(C8, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(5000));
    GetPlacedPinHotXY(C8, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3900)); DrawPowerGNDMils(SchDoc, 5600, 3900);

    // VDD Decoupling Bank (C1..C5)
    DrawWireMils(SchDoc, 1400, 3100, 5400, 3100);
    DrawWireMils(SchDoc, 1400, 3100, 1400, 3400);
    DrawPowerVDDMils(SchDoc, 1400, 3400);

    GetPlacedPinHotXY(C1, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 1400, 3100);
    GetPlacedPinHotXY(C1, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1900)); DrawPowerGNDMils(SchDoc, 1400, 1900);

    GetPlacedPinHotXY(C2, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 2400, 3100);
    GetPlacedPinHotXY(C2, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1900)); DrawPowerGNDMils(SchDoc, 2400, 1900);

    GetPlacedPinHotXY(C3, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 3400, 3100);
    GetPlacedPinHotXY(C3, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1900)); DrawPowerGNDMils(SchDoc, 3400, 1900);

    GetPlacedPinHotXY(C4, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 4400, 3100);
    GetPlacedPinHotXY(C4, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1900)); DrawPowerGNDMils(SchDoc, 4400, 1900);

    GetPlacedPinHotXY(C5, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100));
    GetPlacedPinHotXY(C5, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1900)); DrawPowerGNDMils(SchDoc, 5400, 1900);
end;

procedure BuildBlock4_RF(SchDoc: ISch_Document; LibDoc: ISch_Lib);
var
    L2, C10, L3, C11, L4, C12, C_PI1, L_PI1, C_PI2, E1 : ISch_Component;
    PX, PY : Integer;
begin
    DrawBlockBox(SchDoc, 7600, 1200, 17400, 4400, '4. RF 2.4GHz & Antenna');

    L2    := PlacePart(SchDoc, LibDoc, 'L2',    'L',            '2.7nH',       'L_0402_1005Metric',               'Murata',              'LQG15HS2N7B02D',    '0402',       '',    8800, 3100, eRotate0);
    C10   := PlacePart(SchDoc, LibDoc, 'C10',   'C',            '1.5pF 50V C0G','C_0402_1005Metric',              'Murata',              'GJM1555C1H1R5WB01D','0402',       '',    9600, 2400, eRotate270);
    L3    := PlacePart(SchDoc, LibDoc, 'L3',    'L',            '3.6nH',       'L_0402_1005Metric',               'Murata',              'LQG15HS3N6B02D',    '0402',       '',   10400, 3100, eRotate0);
    C11   := PlacePart(SchDoc, LibDoc, 'C11',   'C',            '2.0pF 50V C0G','C_0402_1005Metric',              'Murata',              'GJM1555C1H2R0WB01D','0402',       '',   11200, 2400, eRotate270);
    L4    := PlacePart(SchDoc, LibDoc, 'L4',    'L',            '3.6nH',       'L_0402_1005Metric',               'Murata',              'LQG15HS3N6B02D',    '0402',       '',   12000, 3100, eRotate0);
    C12   := PlacePart(SchDoc, LibDoc, 'C12',   'C',            '0.3pF 50V C0G','C_0402_1005Metric',              'Murata',              'GJM1555C1HR30WB01D','0402',       '',   12800, 2400, eRotate270);
    C_PI1 := PlacePart(SchDoc, LibDoc, 'C_PI1', 'C',            'DNP',         'C_0402_1005Metric',               'DNP',                 'DNP',               '0402 (DNP)', 'DNP',13500, 2400, eRotate270);
    L_PI1 := PlacePart(SchDoc, LibDoc, 'L_PI1', 'R',            '0R',          'R_0402_1005Metric',               'Yageo',               'RC0402JR-070RL',    '0402',       '',   14200, 3100, eRotate0);
    C_PI2 := PlacePart(SchDoc, LibDoc, 'C_PI2', 'C',            'DNP',         'C_0402_1005Metric',               'DNP',                 'DNP',               '0402 (DNP)', 'DNP',15100, 2400, eRotate270);
    E1    := PlacePart(SchDoc, LibDoc, 'E1',    '2450AT18A100', '2450AT18A100','ANT_Johanson_2450AT18A100_1206', 'Johanson Technology', '2450AT18A0100001E', 'SMD 1206',   '',   16300, 3100, eRotate0);

    // RF_ANT_RAW -> L2
    GetPlacedPinHotXY(L2, '1', PX, PY);
    DrawWireCoord(SchDoc, MilsToCoord(7900), PY, PX, PY);
    DrawNetLabelMils(SchDoc, 7900, 3100, eRotate0, 'RF_ANT_RAW');

    // L2 -> RF_N1 -> L3 (+ C10 shunt)
    GetPlacedPinHotXY(L2, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(10100), PY);
    DrawNetLabelMils(SchDoc, 9300, 3100, eRotate0, 'RF_N1');
    GetPlacedPinHotXY(C10, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 9600, 3100);
    GetPlacedPinHotXY(C10, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1800)); DrawPowerGNDMils(SchDoc, 9600, 1800);

    // L3 -> RF_N2 -> L4 (+ C11 shunt)
    GetPlacedPinHotXY(L3, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(11700), PY);
    DrawNetLabelMils(SchDoc, 10900, 3100, eRotate0, 'RF_N2');
    GetPlacedPinHotXY(C11, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 11200, 3100);
    GetPlacedPinHotXY(C11, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1800)); DrawPowerGNDMils(SchDoc, 11200, 1800);

    // L4 -> ANT_50R -> L_PI1 (+ C12 & C_PI1 shunts)
    GetPlacedPinHotXY(L4, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13900), PY);
    DrawNetLabelMils(SchDoc, 12400, 3100, eRotate0, 'ANT_50R');
    GetPlacedPinHotXY(C12, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 12800, 3100);
    GetPlacedPinHotXY(C12, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1800)); DrawPowerGNDMils(SchDoc, 12800, 1800);
    GetPlacedPinHotXY(C_PI1, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 13500, 3100);
    GetPlacedPinHotXY(C_PI1, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1800)); DrawPowerGNDMils(SchDoc, 13500, 1800);

    // L_PI1 -> ANT_FEED -> E1.1 (+ C_PI2 shunt)
    GetPlacedPinHotXY(L_PI1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(15800), PY);
    DrawNetLabelMils(SchDoc, 14600, 3100, eRotate0, 'ANT_FEED');
    GetPlacedPinHotXY(C_PI2, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(3100)); DrawJunctionMils(SchDoc, 15100, 3100);
    GetPlacedPinHotXY(C_PI2, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(1800)); DrawPowerGNDMils(SchDoc, 15100, 1800);

    // E1.2 (NC) -> No ERC
    DrawNoERCOnPin(SchDoc, E1, '2');
end;

procedure BuildBlock5_BME280(SchDoc: ISch_Document; LibDoc: ISch_Lib);
var
    U3, C19, C20, R2, R3 : ISch_Component;
    PX, PY : Integer;
begin
    DrawBlockBox(SchDoc, 13000, 8000, 17400, 11200, '5. BME280 I2C Sensor');

    U3  := PlacePart(SchDoc, LibDoc, 'U3',  'BME280', 'BME280',        'Bosch_LGA-8_2.5x2.5mm_P0.65mm', 'Bosch Sensortec', 'BME280',          'LGA-8 (2.5x2.5mm)', '', 15100,  9300, eRotate0);
    C19 := PlacePart(SchDoc, LibDoc, 'C19', 'C',      '100nF 16V X7R', 'C_0402_1005Metric',             'Samsung',         'CL05B104KO5NNNC', '0402',              '', 13200,  9500, eRotate270);
    C20 := PlacePart(SchDoc, LibDoc, 'C20', 'C',      '100nF 16V X7R', 'C_0402_1005Metric',             'Samsung',         'CL05B104KO5NNNC', '0402',              '', 13700,  9500, eRotate270);
    R3  := PlacePart(SchDoc, LibDoc, 'R3',  'R',      '4.7k 1%',       'R_0402_1005Metric',             'Yageo',           'RC0402FR-074K7L', '0402',              '', 16100, 10100, eRotate270);
    R2  := PlacePart(SchDoc, LibDoc, 'R2',  'R',      '4.7k 1%',       'R_0402_1005Metric',             'Yageo',           'RC0402FR-074K7L', '0402',              '', 16600, 10100, eRotate270);

    // Top VDD rail for U3, C19, C20, R2, R3
    DrawWireMils(SchDoc, 13200, 10500, 16600, 10500);
    DrawWireMils(SchDoc, 14200, 10500, 14200, 10700);
    DrawJunctionMils(SchDoc, 14200, 10500);
    DrawPowerVDDMils(SchDoc, 14200, 10700);

    // U3.8 (VDD), U3.6 (VDDIO), U3.2 (CSB) -> vertical bus X=14200 up to VDD rail
    DrawWireMils(SchDoc, 14200, 9200, 14200, 10500);
    GetPlacedPinHotXY(U3, '8', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(14200), PY); DrawJunctionCoord(SchDoc, MilsToCoord(14200), PY);
    GetPlacedPinHotXY(U3, '6', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(14200), PY); DrawJunctionCoord(SchDoc, MilsToCoord(14200), PY);
    GetPlacedPinHotXY(U3, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(14200), PY);

    // C19 & C20 decoupling
    GetPlacedPinHotXY(C19, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(10500));
    GetPlacedPinHotXY(C19, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8900)); DrawPowerGNDMils(SchDoc, 13200, 8900);

    GetPlacedPinHotXY(C20, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(10500)); DrawJunctionMils(SchDoc, 13700, 10500);
    GetPlacedPinHotXY(C20, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(8900)); DrawPowerGNDMils(SchDoc, 13700, 8900);

    // U3.1 (GND) -> GND at (14300, 8500)
    GetPlacedPinHotXY(U3, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(14300), PY);
    DrawWireCoord(SchDoc, MilsToCoord(14300), PY, MilsToCoord(14300), MilsToCoord(8500));
    DrawPowerGNDMils(SchDoc, 14300, 8500);

    // U3.5 (SDO = 0x76) & U3.7 (GND) -> GND at (15900, 8500)
    GetPlacedPinHotXY(U3, '5', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(15900), PY);
    GetPlacedPinHotXY(U3, '7', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(15900), PY);
    DrawJunctionCoord(SchDoc, MilsToCoord(15900), PY);
    DrawWireMils(SchDoc, 15900, 9200, 15900, 8500);
    DrawPowerGNDMils(SchDoc, 15900, 8500);

    // U3.4 (SCK) -> I2C_SCL + R3 pull-up
    GetPlacedPinHotXY(U3, '4', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(16100), PY);
    DrawNetLabelCoord(SchDoc, MilsToCoord(15800), PY, eRotate0, 'I2C_SCL');
    GetPlacedPinHotXY(R3, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(10500)); DrawJunctionMils(SchDoc, 16100, 10500);
    GetPlacedPinHotXY(R3, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9600));

    // U3.3 (SDI) -> I2C_SDA + R2 pull-up
    GetPlacedPinHotXY(U3, '3', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(16600), PY);
    DrawNetLabelCoord(SchDoc, MilsToCoord(15800), PY, eRotate0, 'I2C_SDA');
    GetPlacedPinHotXY(R2, '1', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(10500));
    GetPlacedPinHotXY(R2, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(9400));
end;

procedure BuildBlock6_DebugUI(SchDoc: ISch_Document; LibDoc: ISch_Lib);
var
    J2, SW1, R1, C13, TP1, R6, D2 : ISch_Component;
    PX, PY, HX, HY : Integer;
begin
    DrawBlockBox(SchDoc, 13000, 4800, 17400, 7600, '6. SWD Debug, Reset & UI');

    J2  := PlacePart(SchDoc, LibDoc, 'J2',  'TC2030-CTX', 'TC2030-CTX', 'Tag-Connect_TC2030-IDC-FP_2x03_P1.27mm_Vertical', 'Tag-Connect (PCB Footprint)', 'TC2030-CTX-FP',       'PCB Pads (DNP Part)', 'DNP', 14200, 6200, eRotate0);
    SW1 := PlacePart(SchDoc, LibDoc, 'SW1', 'SW_SPST',    'RESET_SW',   'SW_SPST_Omron_B3U-1000P',                          'Omron Electronics',           'B3U-1000P',           'SMD 3.0x2.5mm',       '',    15600, 6700, eRotate0);
    R1  := PlacePart(SchDoc, LibDoc, 'R1',  'R',          '1k 1%',      'R_0402_1005Metric',                                'Yageo',                       'RC0402FR-071KL',      '0402',                '',    15600, 6000, eRotate180);
    C13 := PlacePart(SchDoc, LibDoc, 'C13', 'C',          '3.9pF 50V C0G','C_0402_1005Metric',                              'Murata',                      'GJM1555C1H3R9WB01D',  '0402',                '',    16900, 5700, eRotate270);
    TP1 := PlacePart(SchDoc, LibDoc, 'TP1', 'TP',         'UART_TX',    'TestPoint_Pad_D1.0mm',                             'Custom PCB Pad',              'TP_1MM_SMD',          'PCB Pad',             'DNP', 14200, 5100, eRotate0);
    R6  := PlacePart(SchDoc, LibDoc, 'R6',  'R',          '2.2k 1%',    'R_0402_1005Metric',                                'Yageo',                       'RC0402FR-072K2L',     '0402',                '',    15400, 5100, eRotate0);
    D2  := PlacePart(SchDoc, LibDoc, 'D2',  'LED',        'LED_GREEN',  'LED_0603_1608Metric',                              'Everlight',                   '19-217/GHC-YR1S2/3T', '0603',                '',    16100, 5100, eRotate0);

    // J2 SWD & Power connections
    GetPlacedPinHotXY(J2, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13300), PY);
    DrawWireMils(SchDoc, 13300, 6400, 13300, 6700);
    DrawPowerVDDMils(SchDoc, 13300, 6700);

    GetPlacedPinHotXY(J2, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13100), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(13100), PY, eRotate0, 'SWDIO');
    GetPlacedPinHotXY(J2, '3', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13100), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(13100), PY, eRotate0, 'nRESET');
    GetPlacedPinHotXY(J2, '4', PX, PY); DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13100), PY); DrawNetLabelCoord(SchDoc, MilsToCoord(13100), PY, eRotate0, 'SWDCLK');

    GetPlacedPinHotXY(J2, '5', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13400), PY);
    DrawWireMils(SchDoc, 13400, 6000, 13400, 5600);
    DrawPowerGNDMils(SchDoc, 13400, 5600);

    DrawNoERCOnPin(SchDoc, J2, '6');

    // Reset switch SW1 + R1 + C13 filter
    GetPlacedPinHotXY(SW1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(15000), PY);
    DrawNetLabelMils(SchDoc, 15000, 6700, eRotate0, 'nRESET');
    DrawWireMils(SchDoc, 15000, 6700, 15000, 6000);
    GetPlacedPinHotXY(R1, '2', PX, PY);
    DrawWireCoord(SchDoc, MilsToCoord(15000), PY, PX, PY);

    GetPlacedPinHotXY(SW1, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(16200), PY);
    DrawWireMils(SchDoc, 16200, 6700, 16200, 6400);
    DrawPowerGNDMils(SchDoc, 16200, 6400);

    GetPlacedPinHotXY(R1, '1', PX, PY);
    GetPlacedPinHotXY(C13, '1', HX, HY);
    DrawWireCoord(SchDoc, PX, PY, HX, HY);
    DrawNetLabelMils(SchDoc, 16200, 6000, eRotate0, 'MCU_nRESET');

    GetPlacedPinHotXY(C13, '2', PX, PY); DrawWireCoord(SchDoc, PX, PY, PX, MilsToCoord(5200)); DrawPowerGNDMils(SchDoc, 16900, 5200);

    // UART_TX Test Point
    GetPlacedPinHotXY(TP1, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(13400), PY);
    DrawNetLabelCoord(SchDoc, MilsToCoord(13400), PY, eRotate0, 'UART_TX');

    // Status LED: LED_STATUS -> R6 -> LED_D2_A -> D2.2 (A), D2.1 (K) -> GND
    GetPlacedPinHotXY(R6, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(14700), PY);
    DrawNetLabelMils(SchDoc, 14700, 5100, eRotate0, 'LED_STATUS');

    GetPlacedPinHotXY(R6, '2', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(15800), PY);
    DrawNetLabelMils(SchDoc, 15700, 5100, eRotate0, 'LED_D2_A');

    GetPlacedPinHotXY(D2, '1', PX, PY);
    DrawWireCoord(SchDoc, PX, PY, MilsToCoord(16500), PY);
    DrawWireMils(SchDoc, 16500, 5100, 16500, 4900);
    DrawPowerGNDMils(SchDoc, 16500, 4900);
end;

procedure SetSheetParam(SchDoc: ISch_Document; PName, PVal: String);
var
    Iter   : ISch_Iterator;
    Param  : ISch_Parameter;
    Exists : Boolean;
begin
    if (SchDoc = nil) or (PName = '') then Exit;
    Exists := False;
    Iter := SchDoc.SchIterator_Create;
    Iter.AddFilter_ObjectSet(MkSet(eParameter));
    Param := Iter.FirstSchObject;
    while (Param <> nil) do
    begin
        if (UpperCase(Param.Name) = UpperCase(PName)) then
        begin
            Param.Text := PVal;
            Exists := True;
        end;
        Param := Iter.NextSchObject;
    end;
    SchDoc.SchIterator_Destroy(Iter);

    if not Exists then
    begin
        Param := SchServer.SchObjectFactory(eParameter, eCreate_GlobalCopy);
        if (Param <> nil) then
        begin
            Param.Name := PName;
            Param.Text := PVal;
            Param.ParamType := eParameterType_String;
            Param.IsHidden := True;
            SchDoc.RegisterSchObjectInContainer(Param);
            SchServer.RobotManager.SendMessage(SchDoc.I_ObjectAddress, c_BroadCast,
                SCHM_PrimitiveRegistration, Param.I_ObjectAddress);
        end;
    end;
end;

procedure BuildSchematicSheet(SchDoc: ISch_Document; LibDoc: ISch_Lib);
begin
    SchServer.ProcessControl.PreProcess(SchDoc, '');
    try
        SchDoc.TemplateFileName := '';
        SchDoc.ShowTemplateGraphics := False;
        SchDoc.UseCustomSheet := False;
        SchDoc.SheetStyle := eSheetA2;
        SchDoc.TitleBlockOn := True;
        SchDoc.ReferenceZonesOn := True;
        SchDoc.SetState_xSizeySize;

        SetSheetParam(SchDoc, 'Title',          'nRF54L15 BLE 2.4GHz Environmental Sensor Node');
        SetSheetParam(SchDoc, 'DocumentNumber', 'NRF54L15-ENV-NODE-01');
        SetSheetParam(SchDoc, 'Revision',       '1.0');
        SetSheetParam(SchDoc, 'SheetNumber',    '1');
        SetSheetParam(SchDoc, 'SheetTotal',     '1');
        SetSheetParam(SchDoc, 'Date',           '2026-12-09');
        SetSheetParam(SchDoc, 'DrawnBy',        'Altium Designer 26');

        SchDoc.UpdateDocumentProperties;

        BuildBlock1_PowerLDO(SchDoc, LibDoc);
        BuildBlock2_MCU(SchDoc, LibDoc);
        BuildBlock3_DCDC(SchDoc, LibDoc);
        BuildBlock4_RF(SchDoc, LibDoc);
        BuildBlock5_BME280(SchDoc, LibDoc);
        BuildBlock6_DebugUI(SchDoc, LibDoc);
    finally
        SchServer.ProcessControl.PostProcess(SchDoc, '');
    end;
    SchDoc.GraphicallyInvalidate;
end;

{..............................................................................}
{ Main Entrypoint                                                              }
{..............................................................................}

procedure GenerateAll;
var
    LibDoc : ISch_Lib;
    SchDoc : ISch_Document;
begin
    if (SchServer = nil) or (GetWorkspace = nil) or (Client = nil) then Exit;

    GenLog := TStringList.Create;
    try
        LogLine('=== nRF54L15_Node_Gen started ===');
        if not DirectoryExists(GEN_DIR) then
            ForceDirectories(GEN_DIR);

        // 1. Create and isolate Schematic Library
        GetWorkSpace.DM_CreateNewDocument('SCHLIB');
        LibDoc := SchServer.GetCurrentSchDocument;
        if (LibDoc = nil) or (LibDoc.ObjectID <> eSchLib) then
        begin
            LogLine('ERROR: Failed to create SCHLIB document');
            Exit;
        end;
        DetachFromFocusedProject(LibDoc.DocumentName);

        CreateAllSymbols(LibDoc);
        if not SaveGeneratedDoc(LibDoc.DocumentName, OUT_SCHLIB, 'SCHLIB') then
            LogLine('WARNING: Lib save returned false');

        // 2. Create and isolate Schematic Sheet
        GetWorkSpace.DM_CreateNewDocument('SCH');
        SchDoc := SchServer.GetCurrentSchDocument;
        if (SchDoc = nil) or (SchDoc.ObjectID <> eSheet) then
        begin
            LogLine('ERROR: Failed to create SCH document');
            Exit;
        end;
        DetachFromFocusedProject(SchDoc.DocumentName);

        BuildSchematicSheet(SchDoc, LibDoc);
        if not SaveGeneratedDoc(SchDoc.DocumentName, OUT_SCHDOC, 'SCH') then
            LogLine('WARNING: Sch save returned false');

        LogLine('=== nRF54L15_Node_Gen completed ===');
    finally
        try
            GenLog.SaveToFile(OUT_LOG);
        except
        end;
        GenLog.Free;
    end;
end;
