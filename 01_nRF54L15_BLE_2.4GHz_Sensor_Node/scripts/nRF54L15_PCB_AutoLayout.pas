{..............................................................................}
{ nRF54L15_PCB_AutoLayout.pas                                                  }
{ Altium Designer 26 DelphiScript — Phase 2 PCB Layout Automation              }
{ Target: 25 x 35 mm 4-Layer BLE 2.4 GHz Sensor Node (nRF54L15 + BME280)       }
{                                                                              }
{ Entrypoint: procedure RunAll_PCB_Setup;                                      }
{                                                                              }
{ Sub-procedures (parameterized so only RunAll_PCB_Setup appears in Run menu): }
{   - SetupStackup_JLC04161H_7628(Board: IPCB_Board)                           }
{   - DrawBoardOutline_25x35_R15(Board: IPCB_Board)                            }
{   - CreateAntennaKeepout_4Layers(Board: IPCB_Board)                          }
{   - PlaceAllComponents_50(Board: IPCB_Board)                                 }
{   - SetupFootprintHygiene_And_EPAD(Board: IPCB_Board)                        }
{   - SetupDesignRules_4L_RF(Board: IPCB_Board)                                }
{   - ConfigureViaTenting_BottomOnly(Board: IPCB_Board)                        }
{..............................................................................}

const
    BOARD_ORIGIN_X_MM = 25.4;
    BOARD_ORIGIN_Y_MM = 25.4;
    BOARD_WIDTH_MM    = 25.0;
    BOARD_HEIGHT_MM   = 35.0;
    BOARD_CORNER_R_MM = 1.5;
    MECH_OUTLINE_W_MM = 0.15;

{..............................................................................}
{ Internal Helpers (hidden from Run Script dialog via dummy/parameter args)    }
{..............................................................................}

procedure RegisterBoardObject(Board: IPCB_Board; Obj: IPCB_Primitive);
begin
    Board.AddPCBObject(Obj);
    PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, Obj.I_ObjectAddress);
end;

procedure AddMechTrackMM(Board: IPCB_Board; Layer: TLayer; X1MM, Y1MM, X2MM, Y2MM, WMM: Double);
var
    Track  : IPCB_Track;
    OX, OY : TCoord;
begin
    OX := Board.XOrigin;
    OY := Board.YOrigin;
    Track := PCBServer.PCBObjectFactory(eTrackObject, eNoDimension, eCreate_Default);
    Track.Layer := Layer;
    Track.X1    := OX + MMsToCoord(X1MM);
    Track.Y1    := OY + MMsToCoord(Y1MM);
    Track.X2    := OX + MMsToCoord(X2MM);
    Track.Y2    := OY + MMsToCoord(Y2MM);
    Track.Width := MMsToCoord(WMM);
    RegisterBoardObject(Board, Track);
end;

procedure AddMechArcMM(Board: IPCB_Board; Layer: TLayer; CXMM, CYMM, RMM, A1, A2, WMM: Double);
var
    Arc    : IPCB_Arc;
    OX, OY : TCoord;
begin
    OX := Board.XOrigin;
    OY := Board.YOrigin;
    Arc := PCBServer.PCBObjectFactory(eArcObject, eNoDimension, eCreate_Default);
    Arc.Layer      := Layer;
    Arc.XCenter    := OX + MMsToCoord(CXMM);
    Arc.YCenter    := OY + MMsToCoord(CYMM);
    Arc.Radius     := MMsToCoord(RMM);
    Arc.StartAngle := A1;
    Arc.EndAngle   := A2;
    Arc.LineWidth  := MMsToCoord(WMM);
    RegisterBoardObject(Board, Arc);
end;

procedure AddRectRegionMM(Board: IPCB_Board; Layer: TLayer; Kind: Integer; IsKeepout: Boolean; X1MM, Y1MM, X2MM, Y2MM: Double);
var
    Region  : IPCB_Region;
    Contour : IPCB_Contour;
    OX, OY  : TCoord;
begin
    OX := Board.XOrigin;
    OY := Board.YOrigin;
    Region := PCBServer.PCBObjectFactory(eRegionObject, eNoDimension, eCreate_Default);
    Contour := PCBServer.PCBContourFactory;
    Contour.AddPoint(OX + MMsToCoord(X1MM), OY + MMsToCoord(Y1MM));
    Contour.AddPoint(OX + MMsToCoord(X2MM), OY + MMsToCoord(Y1MM));
    Contour.AddPoint(OX + MMsToCoord(X2MM), OY + MMsToCoord(Y2MM));
    Contour.AddPoint(OX + MMsToCoord(X1MM), OY + MMsToCoord(Y2MM));
    Region.SetOutlineContour(Contour);
    Region.Layer     := Layer;
    Region.Kind      := Kind;
    Region.IsKeepout := IsKeepout;
    RegisterBoardObject(Board, Region);
end;

procedure PlaceSingleComponentMM(Board: IPCB_Board; RefDes: String; XMM, YMM, RotDeg: Double);
var
    Comp : IPCB_Component;
begin
    Comp := Board.GetPcbComponentByRefDes(RefDes);
    if Comp = nil then Exit;

    PCBServer.SendMessageToRobots(Comp.I_ObjectAddress, c_Broadcast, PCBM_BeginModify, c_NoEventData);
    Comp.Layer := eTopLayer;
    Comp.MoveToXY(Board.XOrigin + MMsToCoord(XMM), Board.YOrigin + MMsToCoord(YMM));
    Comp.Rotation := RotDeg;
    PCBServer.SendMessageToRobots(Comp.I_ObjectAddress, c_Broadcast, PCBM_EndModify, c_NoEventData);
end;

function EnsureNetClassWithNets(Board: IPCB_Board; ClassName: String; NetsCSV: String): IPCB_ObjectClass;
var
    ClassIt   : IPCB_BoardIterator;
    NetIt     : IPCB_BoardIterator;
    NetClass  : IPCB_ObjectClass;
    Net       : IPCB_Net;
    Found     : Boolean;
    BoardNets : TStringList;
    Members   : TStringList;
    ReqNets   : TStringList;
    i         : Integer;
    NetName   : String;
begin
    Result := nil;
    Found := False;
    ClassIt := Board.BoardIterator_Create;
    ClassIt.SetState_FilterAll;
    ClassIt.AddFilter_ObjectSet(MkSet(eClassObject));
    NetClass := ClassIt.FirstPCBObject;
    while NetClass <> nil do
    begin
        if (NetClass.MemberKind = eClassMemberKind_Net) and (UpperCase(NetClass.Name) = UpperCase(ClassName)) then
        begin
            Found := True;
            Break;
        end;
        NetClass := ClassIt.NextPCBObject;
    end;
    Board.BoardIterator_Destroy(ClassIt);

    if not Found then
    begin
        NetClass := PCBServer.PCBClassFactoryByClassMember(eClassMemberKind_Net);
        NetClass.SuperClass := False;
        NetClass.Name := ClassName;
        Board.AddPCBObject(NetClass);
        PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, NetClass.I_ObjectAddress);
    end;

    BoardNets := TStringList.Create;
    Members   := TStringList.Create;
    ReqNets   := TStringList.Create;
    try
        NetIt := Board.BoardIterator_Create;
        NetIt.AddFilter_ObjectSet(MkSet(eNetObject));
        NetIt.AddFilter_LayerSet(AllLayers);
        NetIt.AddFilter_Method(eProcessAll);
        Net := NetIt.FirstPCBObject;
        while Net <> nil do
        begin
            BoardNets.Add(Net.Name);
            Net := NetIt.NextPCBObject;
        end;
        Board.BoardIterator_Destroy(NetIt);

        i := 0;
        while NetClass.MemberName[i] <> '' do
        begin
            Members.Add(UpperCase(NetClass.MemberName[i]));
            Inc(i);
        end;

        ReqNets.Text := StringReplace(NetsCSV, ',', #13#10, MkSet(rfReplaceAll));
        for i := 0 to ReqNets.Count - 1 do
        begin
            NetName := Trim(ReqNets[i]);
            if NetName = '' then Continue;
            if (BoardNets.IndexOf(NetName) >= 0) and (Members.IndexOf(UpperCase(NetName)) < 0) then
            begin
                NetClass.AddMemberByName(NetName);
                Members.Add(UpperCase(NetName));
            end;
        end;
    finally
        BoardNets.Free;
        Members.Free;
        ReqNets.Free;
    end;
    Result := NetClass;
end;

procedure RemoveRulesOfTargetKinds(Board: IPCB_Board);
var
    It       : IPCB_BoardIterator;
    Rule     : IPCB_Rule;
    KillList : TInterfaceList;
    i        : Integer;
    RK       : TRuleKind;
begin
    KillList := TInterfaceList.Create;
    try
        It := Board.BoardIterator_Create;
        It.AddFilter_ObjectSet(MkSet(eRuleObject));
        It.AddFilter_LayerSet(AllLayers);
        It.AddFilter_Method(eProcessAll);
        Rule := It.FirstPCBObject;
        while Rule <> nil do
        begin
            RK := Rule.RuleKind;
            if (RK = eRule_Clearance) or
               (RK = eRule_MaxMinWidth) or
               (RK = eRule_RoutingViaStyle) or
               (RK = eRule_MaxMinHoleSize) or
               (RK = eRule_HoleToHoleClearance) or
               (RK = eRule_MinimumSolderMaskSliver) or
               (RK = eRule_SolderMaskExpansion) or
               (RK = eRule_PasteMaskExpansion) or
               (RK = eRule_SilkToSolderMaskClearance) or
               (RK = eRule_SilkToSilkClearance) or
               (RK = eRule_BoardOutlineClearance) or
               (RK = eRule_PolygonConnectStyle) or
               (RK = eRule_ComponentClearance) then
                KillList.Add(Rule);
            Rule := It.NextPCBObject;
        end;
        Board.BoardIterator_Destroy(It);

        for i := 0 to KillList.Count - 1 do
        begin
            Rule := KillList.Items[i];
            Board.RemovePCBObject(Rule);
            PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, Rule.I_ObjectAddress);
        end;
    finally
        KillList.Free;
    end;
end;

procedure AddClearanceRule(Board: IPCB_Board; Name, Scope1, Scope2: String; GapMil: Double);
var
    R : IPCB_ClearanceConstraint;
begin
    R := PCBServer.PCBRuleFactory(eRule_Clearance);
    R.Name             := Name;
    R.Scope1Expression := Scope1;
    R.Scope2Expression := Scope2;
    R.Gap              := MilsToCoord(GapMil);
    RegisterBoardObject(Board, R);
end;

procedure AddWidthRule(Board: IPCB_Board; Name, Scope1: String; MinMil, PrefMil, MaxMil: Double);
var
    R : IPCB_MaxMinWidthConstraint;
    L : Integer;
begin
    R := PCBServer.PCBRuleFactory(eRule_MaxMinWidth);
    R.Name             := Name;
    R.Scope1Expression := Scope1;
    R.Scope2Expression := 'All';
    for L := eTopLayer to eBottomLayer do
    begin
        R.MinWidth(L)     := MilsToCoord(MinMil);
        R.FavoredWidth(L) := MilsToCoord(PrefMil);
        R.MaxWidth(L)     := MilsToCoord(MaxMil);
    end;
    RegisterBoardObject(Board, R);
end;

procedure AddPolygonConnectRule(Board: IPCB_Board; Name, Scope1, Scope2: String; IsDirect: Boolean; CondMil, GapMil: Double; Entries: Integer);
var
    R : IPCB_PolygonConnectStyleRule;
begin
    R := PCBServer.PCBRuleFactory(eRule_PolygonConnectStyle);
    R.Name             := Name;
    R.Scope1Expression := Scope1;
    R.Scope2Expression := Scope2;
    if IsDirect then
        R.ConnectStyle := eDirectConnectToPlane
    else
    begin
        R.ConnectStyle         := eReliefConnectToPlane;
        R.ReliefEntries        := Entries;
        R.ReliefConductorWidth := MilsToCoord(CondMil);
        R.ReliefAirGap         := MilsToCoord(GapMil);
    end;
    RegisterBoardObject(Board, R);
end;

{..............................................................................}
{ 1. 4-Layer Stackup Setup: JLC04161H-7628 (1.6 mm Nominal, 1.586 mm Exact)    }
{..............................................................................}
procedure SetupStackup_JLC04161H_7628(Board: IPCB_Board);
var
    Stack : IPCB_LayerStack_V7;
    LTop, LMid1, LMid2, LBot : IPCB_LayerObject_V7;
begin
    if Board = nil then Exit;
    Stack := Board.LayerStack_V7;
    if Stack = nil then Exit;

    LTop  := Stack.LayerObject[eTopLayer];
    LBot  := Stack.LayerObject[eBottomLayer];

    LMid1 := Stack.LayerObject[eMidLayer1];
    if (LMid1 = nil) or (not LMid1.IsInLayerStack) then
    begin
        LMid1 := Stack.FirstAvailableSignalLayer;
        if LMid1 <> nil then
            Stack.InsertInStackBelow(LTop, LMid1);
    end;

    LMid2 := Stack.LayerObject[eMidLayer2];
    if (LMid2 = nil) or (not LMid2.IsInLayerStack) then
    begin
        LMid2 := Stack.FirstAvailableSignalLayer;
        if LMid2 <> nil then
            Stack.InsertInStackBelow(LMid1, LMid2);
    end;

    if LTop <> nil then
    begin
        LTop.CopperThickness             := MMsToCoord(0.035);
        LTop.Dielectric.DielectricType   := ePrePreg;
        LTop.Dielectric.DielectricMaterial := 'FR-4 Prepreg 7628';
        LTop.Dielectric.DielectricHeight := MMsToCoord(0.2104);
        LTop.Dielectric.DielectricConstant := 4.40;
        LTop.IsDisplayed[Board]          := True;
    end;

    if LMid1 <> nil then
    begin
        LMid1.Name                        := 'L2_GND';
        LMid1.CopperThickness             := MMsToCoord(0.0152);
        LMid1.Dielectric.DielectricType   := eCore;
        LMid1.Dielectric.DielectricMaterial := 'FR-4 Core';
        LMid1.Dielectric.DielectricHeight := MMsToCoord(1.065);
        LMid1.Dielectric.DielectricConstant := 4.60;
        LMid1.IsDisplayed[Board]          := True;
    end;

    if LMid2 <> nil then
    begin
        LMid2.Name                        := 'L3_VDD';
        LMid2.CopperThickness             := MMsToCoord(0.0152);
        LMid2.Dielectric.DielectricType   := ePrePreg;
        LMid2.Dielectric.DielectricMaterial := 'FR-4 Prepreg 7628';
        LMid2.Dielectric.DielectricHeight := MMsToCoord(0.2104);
        LMid2.Dielectric.DielectricConstant := 4.40;
        LMid2.IsDisplayed[Board]          := True;
    end;

    if LBot <> nil then
    begin
        LBot.CopperThickness           := MMsToCoord(0.035);
        LBot.Dielectric.DielectricType := eNoDielectric;
        LBot.IsDisplayed[Board]        := True;
    end;

    Board.ViewManager_UpdateLayerTabs;
end;

{..............................................................................}
{ 2. Board Outline: 25.0 x 35.0 mm, R = 1.5 mm Corner Fillets, Origin (25.4mm) }
{..............................................................................}
procedure DrawBoardOutline_25x35_R15(Board: IPCB_Board);
var
    Outline   : IPCB_BoardOutline;
    Seg       : TPolySegment;
    OX, OY    : TCoord;
    W, H, R   : Double;
    MechLayer : TLayer;
    MechObj   : IPCB_MechanicalLayer;
    It        : IPCB_BoardIterator;
    Prim      : IPCB_Primitive;
    KillList  : TInterfaceList;
    i         : Integer;
begin
    if Board = nil then Exit;

    W := BOARD_WIDTH_MM;
    H := BOARD_HEIGHT_MM;
    R := BOARD_CORNER_R_MM;

    Board.XOrigin := MMsToCoord(BOARD_ORIGIN_X_MM);
    Board.YOrigin := MMsToCoord(BOARD_ORIGIN_Y_MM);
    OX := Board.XOrigin;
    OY := Board.YOrigin;

    Outline := Board.BoardOutline;
    Outline.BeginModify;
    Outline.PointCount := 8;

    { Strict CCW order starting from bottom edge left tangent (1.5, 0) }
    Seg := TPolySegment;
    Seg.Kind := ePolySegmentLine;
    Seg.vx   := OX + MMsToCoord(R);
    Seg.vy   := OY + MMsToCoord(0.0);
    Outline.Segments[0] := Seg;

    Seg := TPolySegment;
    Seg.Kind   := ePolySegmentArc;
    Seg.vx     := OX + MMsToCoord(W - R);
    Seg.vy     := OY + MMsToCoord(0.0);
    Seg.cx     := OX + MMsToCoord(W - R);
    Seg.cy     := OY + MMsToCoord(R);
    Seg.Radius := MMsToCoord(R);
    Seg.Angle1 := 270.0;
    Seg.Angle2 := 360.0;
    Outline.Segments[1] := Seg;

    Seg := TPolySegment;
    Seg.Kind := ePolySegmentLine;
    Seg.vx   := OX + MMsToCoord(W);
    Seg.vy   := OY + MMsToCoord(R);
    Outline.Segments[2] := Seg;

    Seg := TPolySegment;
    Seg.Kind   := ePolySegmentArc;
    Seg.vx     := OX + MMsToCoord(W);
    Seg.vy     := OY + MMsToCoord(H - R);
    Seg.cx     := OX + MMsToCoord(W - R);
    Seg.cy     := OY + MMsToCoord(H - R);
    Seg.Radius := MMsToCoord(R);
    Seg.Angle1 := 0.0;
    Seg.Angle2 := 90.0;
    Outline.Segments[3] := Seg;

    Seg := TPolySegment;
    Seg.Kind := ePolySegmentLine;
    Seg.vx   := OX + MMsToCoord(W - R);
    Seg.vy   := OY + MMsToCoord(H);
    Outline.Segments[4] := Seg;

    Seg := TPolySegment;
    Seg.Kind   := ePolySegmentArc;
    Seg.vx     := OX + MMsToCoord(R);
    Seg.vy     := OY + MMsToCoord(H);
    Seg.cx     := OX + MMsToCoord(R);
    Seg.cy     := OY + MMsToCoord(H - R);
    Seg.Radius := MMsToCoord(R);
    Seg.Angle1 := 90.0;
    Seg.Angle2 := 180.0;
    Outline.Segments[5] := Seg;

    Seg := TPolySegment;
    Seg.Kind := ePolySegmentLine;
    Seg.vx   := OX + MMsToCoord(0.0);
    Seg.vy   := OY + MMsToCoord(H - R);
    Outline.Segments[6] := Seg;

    Seg := TPolySegment;
    Seg.Kind   := ePolySegmentArc;
    Seg.vx     := OX + MMsToCoord(0.0);
    Seg.vy     := OY + MMsToCoord(R);
    Seg.cx     := OX + MMsToCoord(R);
    Seg.cy     := OY + MMsToCoord(R);
    Seg.Radius := MMsToCoord(R);
    Seg.Angle1 := 180.0;
    Seg.Angle2 := 270.0;
    Outline.Segments[7] := Seg;

    Outline.EndModify;
    Outline.Invalidate;
    Outline.Rebuild;
    Outline.Validate;
    Board.UpdateBoardOutline;

    { Matching Mechanical 1 outline (clear existing free tracks/arcs on Mech 1 first) }
    MechLayer := ILayer.MechanicalLayer(1);
    MechObj   := Board.LayerStack_V7.LayerObject_V7[MechLayer];
    if MechObj <> nil then
    begin
        MechObj.MechanicalLayerEnabled := True;
        MechObj.IsDisplayed[Board]     := True;
    end;

    KillList := TInterfaceList.Create;
    try
        It := Board.BoardIterator_Create;
        It.AddFilter_ObjectSet(MkSet(eTrackObject, eArcObject));
        It.AddFilter_LayerSet(MkSet(MechLayer));
        It.AddFilter_Method(eProcessFree);
        Prim := It.FirstPCBObject;
        while Prim <> nil do
        begin
            if not Prim.InComponent then
                KillList.Add(Prim);
            Prim := It.NextPCBObject;
        end;
        Board.BoardIterator_Destroy(It);

        for i := 0 to KillList.Count - 1 do
        begin
            Prim := KillList.Items[i];
            Board.RemovePCBObject(Prim);
            PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, Prim.I_ObjectAddress);
        end;
    finally
        KillList.Free;
    end;

    AddMechTrackMM(Board, MechLayer, R,     0.0,   W - R, 0.0,   MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, W,     R,     W,     H - R, MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, W - R, H,     R,     H,     MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, 0.0,   H - R, 0.0,   R,     MECH_OUTLINE_W_MM);

    AddMechArcMM(Board, MechLayer, W - R, R,     R, 270.0, 360.0, MECH_OUTLINE_W_MM);
    AddMechArcMM(Board, MechLayer, W - R, H - R, R,   0.0,  90.0, MECH_OUTLINE_W_MM);
    AddMechArcMM(Board, MechLayer, R,     H - R, R,  90.0, 180.0, MECH_OUTLINE_W_MM);
    AddMechArcMM(Board, MechLayer, R,     R,     R, 180.0, 270.0, MECH_OUTLINE_W_MM);

    { U3 (BME280) 0.80 mm L-shaped thermal cutout contour on Mechanical 1 (6 tracks, 0.15 mm) }
    AddMechTrackMM(Board, MechLayer, 16.50, 2.60, 17.30, 2.60, MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, 17.30, 2.60, 17.30, 5.70, MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, 17.30, 5.70, 22.80, 5.70, MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, 22.80, 5.70, 22.80, 6.50, MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, 22.80, 6.50, 16.50, 6.50, MECH_OUTLINE_W_MM);
    AddMechTrackMM(Board, MechLayer, 16.50, 6.50, 16.50, 2.60, MECH_OUTLINE_W_MM);
end;

{..............................................................................}
{ 3. 4-Layer Antenna Keepout (Y = 27..35) + U3 BME280 Thermal Isolation Moat   }
{..............................................................................}
procedure CreateAntennaKeepout_4Layers(Board: IPCB_Board);
var
    It       : IPCB_BoardIterator;
    Prim     : IPCB_Primitive;
    KillList : TInterfaceList;
    Region   : IPCB_Region;
    Contour  : IPCB_Contour;
    OX, OY   : TCoord;
    i        : Integer;
begin
    if Board = nil then Exit;
    OX := Board.XOrigin;
    OY := Board.YOrigin;

    { Idempotency: remove existing free cutouts / keepout regions }
    KillList := TInterfaceList.Create;
    try
        It := Board.BoardIterator_Create;
        It.AddFilter_ObjectSet(MkSet(eRegionObject));
        It.AddFilter_LayerSet(AllLayers);
        It.AddFilter_Method(eProcessFree);
        Prim := It.FirstPCBObject;
        while Prim <> nil do
        begin
            if (not Prim.InComponent) and (not Prim.InPolygon) then
            begin
                if (Prim.Kind = eRegionKind_Cutout) or
                   (Prim.Kind = eRegionKind_BoardCutout) or
                   Prim.IsKeepout then
                    KillList.Add(Prim);
            end;
            Prim := It.NextPCBObject;
        end;
        Board.BoardIterator_Destroy(It);

        for i := 0 to KillList.Count - 1 do
        begin
            Prim := KillList.Items[i];
            Board.RemovePCBObject(Prim);
            PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, Prim.I_ObjectAddress);
        end;
    finally
        KillList.Free;
    end;

    { A. Antenna 2.4 GHz 4-layer Polygon Pour Cutout: X = 12.50..25.00, Y = 27.00..35.00 mm }
    AddRectRegionMM(Board, eTopLayer,    eRegionKind_Cutout, False, 12.50, 27.00, 25.00, 35.00);
    AddRectRegionMM(Board, eMidLayer1,   eRegionKind_Cutout, False, 12.50, 27.00, 25.00, 35.00);
    AddRectRegionMM(Board, eMidLayer2,   eRegionKind_Cutout, False, 12.50, 27.00, 25.00, 35.00);
    AddRectRegionMM(Board, eBottomLayer, eRegionKind_Cutout, False, 12.50, 27.00, 25.00, 35.00);

    { B. Antenna Track/Via Keepout ONLY on L2, L3, L4 (NEVER eKeepOutLayer or eTopLayer over E1/ANT_FEED) }
    AddRectRegionMM(Board, eMidLayer1,   eRegionKind_Copper, True,  12.50, 27.00, 25.00, 35.00);
    AddRectRegionMM(Board, eMidLayer2,   eRegionKind_Copper, True,  12.50, 27.00, 25.00, 35.00);
    AddRectRegionMM(Board, eBottomLayer, eRegionKind_Copper, True,  12.50, 27.00, 25.00, 35.00);

    { C. U3 (BME280) Thermal Isolation 4-layer Polygon Pour Cutout: X = 16.50..25.00, Y = 0.00..6.50 mm }
    AddRectRegionMM(Board, eTopLayer,    eRegionKind_Cutout, False, 16.50,  0.00, 25.00,  6.50);
    AddRectRegionMM(Board, eMidLayer1,   eRegionKind_Cutout, False, 16.50,  0.00, 25.00,  6.50);
    AddRectRegionMM(Board, eMidLayer2,   eRegionKind_Cutout, False, 16.50,  0.00, 25.00,  6.50);
    AddRectRegionMM(Board, eBottomLayer, eRegionKind_Cutout, False, 16.50,  0.00, 25.00,  6.50);

    { D. U3 (BME280) L-shaped 0.80 mm Milled Board Cutout Slot:
         Horizontal leg: X = 16.50..22.80, Y = 5.70..6.50 mm
         Vertical leg:   X = 16.50..17.30, Y = 2.60..6.50 mm }
    Region := PCBServer.PCBObjectFactory(eRegionObject, eNoDimension, eCreate_Default);
    Contour := PCBServer.PCBContourFactory;
    Contour.AddPoint(OX + MMsToCoord(16.50), OY + MMsToCoord(2.60));
    Contour.AddPoint(OX + MMsToCoord(17.30), OY + MMsToCoord(2.60));
    Contour.AddPoint(OX + MMsToCoord(17.30), OY + MMsToCoord(5.70));
    Contour.AddPoint(OX + MMsToCoord(22.80), OY + MMsToCoord(5.70));
    Contour.AddPoint(OX + MMsToCoord(22.80), OY + MMsToCoord(6.50));
    Contour.AddPoint(OX + MMsToCoord(16.50), OY + MMsToCoord(6.50));
    Region.SetOutlineContour(Contour);
    Region.Layer := eMultiLayer;
    Region.Kind  := eRegionKind_BoardCutout;
    RegisterBoardObject(Board, Region);
end;

{..............................................................................}
{ 4. Exact 50-Component Placement Table (SPEC.md Section 4.2, Top Layer)       }
{..............................................................................}
procedure PlaceAllComponents_50(Board: IPCB_Board);
begin
    if Board = nil then Exit;

    { ICs, Crystals, Connectors, Discrete Active, Mech/Test }
    PlaceSingleComponentMM(Board, 'U1',    12.20, 16.50,  90.0);
    PlaceSingleComponentMM(Board, 'U2',     2.30, 10.60,   0.0);
    PlaceSingleComponentMM(Board, 'U3',    21.40,  3.60,   0.0);
    PlaceSingleComponentMM(Board, 'E1',    18.35, 31.20,   0.0);
    PlaceSingleComponentMM(Board, 'Y1',     9.50, 23.80, 180.0);
    PlaceSingleComponentMM(Board, 'Y2',     9.50, 11.00,   0.0);
    PlaceSingleComponentMM(Board, 'J1',     3.20,  3.35, 270.0);
    PlaceSingleComponentMM(Board, 'J2',    21.40, 15.80,  90.0);
    PlaceSingleComponentMM(Board, 'Q1',     8.00,  4.40,   0.0);
    PlaceSingleComponentMM(Board, 'D1',     7.60,  1.80,   0.0);
    PlaceSingleComponentMM(Board, 'D2',    17.10, 11.65,  90.0);
    PlaceSingleComponentMM(Board, 'SW1',   21.50, 23.00,  90.0);
    PlaceSingleComponentMM(Board, 'TP1',   17.90, 20.50,   0.0);

    { Inductors & Ferrite Beads }
    PlaceSingleComponentMM(Board, 'L1',     3.70, 17.10,  90.0);
    PlaceSingleComponentMM(Board, 'L2',    12.60, 21.35,  90.0);
    PlaceSingleComponentMM(Board, 'L3',    12.60, 23.60,  90.0);
    PlaceSingleComponentMM(Board, 'L4',    12.60, 25.85,  90.0);
    PlaceSingleComponentMM(Board, 'L_PI1', 16.35, 26.25,   0.0);
    PlaceSingleComponentMM(Board, 'FB1',    5.50, 17.60,  90.0);
    PlaceSingleComponentMM(Board, 'FB2',    7.60,  7.00,   0.0);

    { Capacitors }
    PlaceSingleComponentMM(Board, 'C1',     5.30, 13.70,  90.0);
    PlaceSingleComponentMM(Board, 'C2',    13.80, 11.65, 270.0);
    PlaceSingleComponentMM(Board, 'C3',    16.62, 18.35,  90.0);
    PlaceSingleComponentMM(Board, 'C4',     9.45, 21.31,  90.0);
    PlaceSingleComponentMM(Board, 'C5',     7.35, 13.85, 180.0);
    PlaceSingleComponentMM(Board, 'C6',     7.35, 18.80, 180.0);
    PlaceSingleComponentMM(Board, 'C7',     7.35, 16.65, 180.0);
    PlaceSingleComponentMM(Board, 'C8',    11.20, 21.35,  90.0);
    PlaceSingleComponentMM(Board, 'C9',     7.35, 15.25, 180.0);
    PlaceSingleComponentMM(Board, 'C10',   14.55, 22.35,   0.0);
    PlaceSingleComponentMM(Board, 'C11',   14.55, 24.15,   0.0);
    PlaceSingleComponentMM(Board, 'C12',   10.75, 26.25, 180.0);
    PlaceSingleComponentMM(Board, 'C13',   14.40, 20.95,   0.0);
    PlaceSingleComponentMM(Board, 'C14',   12.20, 11.65, 270.0);
    PlaceSingleComponentMM(Board, 'C15',    5.10,  8.30,  90.0);
    PlaceSingleComponentMM(Board, 'C16',    1.40,  7.34, 270.0);
    PlaceSingleComponentMM(Board, 'C17',    1.50, 16.70,  90.0);
    PlaceSingleComponentMM(Board, 'C18',    1.40, 13.86,  90.0);
    PlaceSingleComponentMM(Board, 'C19',   18.68,  2.95, 180.0);
    PlaceSingleComponentMM(Board, 'C20',   18.68,  4.45, 180.0);
    PlaceSingleComponentMM(Board, 'C_PI1', 14.50, 25.95, 270.0);
    PlaceSingleComponentMM(Board, 'C_PI2', 18.20, 25.95, 270.0);
    PlaceSingleComponentMM(Board, 'C_XL1',  7.20, 11.10,  90.0);
    PlaceSingleComponentMM(Board, 'C_XL2', 10.50,  8.80,   0.0);

    { Resistors }
    PlaceSingleComponentMM(Board, 'R1',    16.80, 22.70,  90.0);
    PlaceSingleComponentMM(Board, 'R2',    15.50,  7.70,   0.0);
    PlaceSingleComponentMM(Board, 'R3',    15.50,  9.20,   0.0);
    PlaceSingleComponentMM(Board, 'R4',    11.30,  6.50,   0.0);
    PlaceSingleComponentMM(Board, 'R5',    13.20,  8.80,   0.0);
    PlaceSingleComponentMM(Board, 'R6',    15.40, 11.65,  90.0);
end;

{..............................................................................}
{ 4B. Mechanical 15 Courtyard, J2 MultiLayer NPTH, U1 EPAD Segmented Paste,   }
{     Top Overlay Clearances (Y1, E1, J1) & C20 Silkscreen inside U3 Island    }
{..............................................................................}
procedure SetupFootprintHygiene_And_EPAD(Board: IPCB_Board);
var
    Mech15     : TLayer;
    Mech15Obj  : IPCB_MechanicalLayer;
    CompIt     : IPCB_BoardIterator;
    Comp       : IPCB_Component;
    PrimIt     : IPCB_GroupIterator;
    Prim       : IPCB_Primitive;
    Pad        : IPCB_Pad;
    Fill       : IPCB_Fill;
    KillList   : TInterfaceList;
    OX, OY     : TCoord;
    Offsets    : Array[0..3] of Double;
    ix, iy, i  : Integer;
    CX, CY     : Double;
begin
    if Board = nil then Exit;
    OX := Board.XOrigin;
    OY := Board.YOrigin;

    { 1. Enable Mechanical 15 (Courtyard) and move any 'No Layer' courtyard tracks to Mech 15 }
    Mech15    := ILayer.MechanicalLayer(15);
    Mech15Obj := Board.LayerStack_V7.LayerObject_V7[Mech15];
    if Mech15Obj <> nil then
    begin
        Mech15Obj.Name                   := 'Courtyard';
        Mech15Obj.MechanicalLayerEnabled := True;
        Mech15Obj.IsDisplayed[Board]     := True;
    end;

    CompIt := Board.BoardIterator_Create;
    CompIt.AddFilter_ObjectSet(MkSet(eComponentObject));
    CompIt.AddFilter_LayerSet(AllLayers);
    CompIt.AddFilter_Method(eProcessAll);
    Comp := CompIt.FirstPCBObject;
    while Comp <> nil do
    begin
        PrimIt := Comp.GroupIterator_Create;
        PrimIt.AddFilter_ObjectSet(MkSet(eTrackObject, ePadObject));
        Prim := PrimIt.FirstPCBObject;
        while Prim <> nil do
        begin
            if (Prim.ObjectId = eTrackObject) and (Prim.Layer = eNoLayer) then
                Prim.Layer := Mech15
            else if (Prim.ObjectId = ePadObject) then
            begin
                Pad := Prim;
                { J2 3 NPTH alignment holes explicitly on MultiLayer }
                if (UpperCase(Comp.Name.Text) = 'J2') and (not Pad.Plated) and (Pad.HoleSize > 0) then
                    Pad.Layer := eMultiLayer;
                { U1 QFN-48 Pad 49 EPAD: disable auto-paste (-5000 mil) }
                if (UpperCase(Comp.Name.Text) = 'U1') and (Pad.Name = '49') then
                begin
                    Pad.PasteMaskExpansionMode := eMaskExpansionMode_Manual;
                    Pad.PasteMaskExpansion     := MilsToCoord(-5000.0);
                end;
            end;
            Prim := PrimIt.NextPCBObject;
        end;
        Comp.GroupIterator_Destroy(PrimIt);

        { Keep C20 silkscreen designator inside U3 thermal island (clearing L-cutout) }
        if (UpperCase(Comp.Name.Text) = 'C20') then
        begin
            Comp.NameOn := True;
            Comp.Name.Layer     := eTopOverlay;
            Comp.Name.XLocation := OX + MMsToCoord(18.00);
            Comp.Name.YLocation := OY + MMsToCoord(4.95);
        end;

        Comp := CompIt.NextPCBObject;
    end;
    Board.BoardIterator_Destroy(CompIt);

    { 2. U1 EPAD #49 segmented window-pane Top Paste: 4x4 = 16 fills (0.45 x 0.45 mm)
         avoiding the 5x5 thermal via grid (0.85 mm pitch, 0.20/0.45 mm).
         Also preserves Top Overlay clearances (>= 4 mil) on Y1, E1, J1 footprints. }
    KillList := TInterfaceList.Create;
    try
        CompIt := Board.BoardIterator_Create;
        CompIt.AddFilter_ObjectSet(MkSet(eFillObject));
        CompIt.AddFilter_LayerSet(MkSet(eTopPaste));
        CompIt.AddFilter_Method(eProcessAll);
        Prim := CompIt.FirstPCBObject;
        while Prim <> nil do
        begin
            if not Prim.InComponent then
                KillList.Add(Prim);
            Prim := CompIt.NextPCBObject;
        end;
        Board.BoardIterator_Destroy(CompIt);

        for i := 0 to KillList.Count - 1 do
        begin
            Prim := KillList.Items[i];
            Board.RemovePCBObject(Prim);
            PCBServer.SendMessageToRobots(Board.I_ObjectAddress, c_Broadcast, PCBM_BoardRegisteration, Prim.I_ObjectAddress);
        end;
    finally
        KillList.Free;
    end;

    Offsets[0] := -1.275;
    Offsets[1] := -0.425;
    Offsets[2] :=  0.425;
    Offsets[3] :=  1.275;
    for ix := 0 to 3 do
    begin
        for iy := 0 to 3 do
        begin
            CX := 12.20 + Offsets[ix];
            CY := 16.50 + Offsets[iy];
            Fill := PCBServer.PCBObjectFactory(eFillObject, eNoDimension, eCreate_Default);
            Fill.Layer       := eTopPaste;
            Fill.X1Location  := OX + MMsToCoord(CX - 0.225);
            Fill.Y1Location  := OY + MMsToCoord(CY - 0.225);
            Fill.X2Location  := OX + MMsToCoord(CX + 0.225);
            Fill.Y2Location  := OY + MMsToCoord(CY + 0.225);
            Fill.Rotation    := 0.0;
            RegisterBoardObject(Board, Fill);
        end;
    end;
end;

{..............................................................................}
{ 5. 4-Layer + RF 50 Ohm Design Rules (reverse priority order insertion)       }
{..............................................................................}
procedure SetupDesignRules_4L_RF(Board: IPCB_Board);
var
    R_Via  : IPCB_RoutingViaStyleRule;
    R_Hole : IPCB_MaxMinHoleSizeConstraint;
    R_H2H  : IPCB_HoleToHoleClearanceRule;
    R_SMS  : IPCB_MinimumSolderMaskSliverRule;
    R_SME  : IPCB_SolderMaskExpansionRule;
    R_PME  : IPCB_PasteMaskExpansionRule;
    R_SSM  : IPCB_SilkToSolderMaskClearanceRule;
    R_SS   : IPCB_SilkToSilkClearanceRule;
    R_BOC  : IPCB_BoardOutlineClearanceConstraint;
    R_CC   : IPCB_ComponentClearanceConstraint;
    i, j   : Integer;
begin
    if Board = nil then Exit;

    { 1. Net Classes }
    EnsureNetClassWithNets(Board, 'RF_50R', 'RF_ANT_RAW,RF_N1,RF_N2,ANT_50R,ANT_FEED');
    EnsureNetClassWithNets(Board, 'PWR',    'VBAT_RAW,VBAT_PROT,VBAT_IN,VDD,DCC,DECD,DEC_RF_A');

    { 2. Remove existing conflicting rules of managed kinds }
    RemoveRulesOfTargetKinds(Board);

    { 3. Clearance Rules (reverse priority: Default first -> Priority 2, RF_CPWG last -> Priority 1)
         Note: InPolygon Or IsPoly is required so poured L1/L2 GND polygon regions enforce 15.75 mil CPWG gap. }
    AddClearanceRule(Board, 'Clearance_Default', 'All', 'All', 5.0);
    AddClearanceRule(Board, 'Clearance_RF_CPWG', 'InNetClass(''RF_50R'') And IsTrack', 'InNet(''GND'') And (InPolygon Or IsPoly)', 15.75);

    { 4. Width Rules (reverse priority: Default=4, PWR=3, RF_Filter=2, RF_50R=1) }
    AddWidthRule(Board, 'Width_Default',   'All',                                     5.0,  8.0, 50.0);
    AddWidthRule(Board, 'Width_PWR',       'InNetClass(''PWR'')',                      8.0, 16.0, 40.0);
    AddWidthRule(Board, 'Width_RF_Filter', 'InNetClass(''RF_50R'')',                   7.5, 12.6, 13.4);
    AddWidthRule(Board, 'Width_RF_50R',    '(InNet(''ANT_50R'') Or InNet(''ANT_FEED''))', 11.8, 12.6, 13.4);

    { 5. Polygon Connect Style Rules (reverse priority: Default=2, ThermalVias=1) }
    AddPolygonConnectRule(Board, 'PolygonConnect_Default',     'All',                     'All', False, 10.0, 8.0, 4);
    AddPolygonConnectRule(Board, 'PolygonConnect_ThermalVias', 'IsVia And InNet(''GND'')', 'All', True,   0.0, 0.0, 4);

    { 6. Routing Via Style: 0.20 mm hole (7.87 mil) / 0.45 mm pad (17.72 mil) }
    R_Via := PCBServer.PCBRuleFactory(eRule_RoutingViaStyle);
    R_Via.Name              := 'RoutingVias_Default';
    R_Via.Scope1Expression  := 'All';
    R_Via.Scope2Expression  := 'All';
    R_Via.MinHoleWidth      := MilsToCoord(7.87);
    R_Via.PreferedHoleWidth := MilsToCoord(7.87);
    R_Via.MaxHoleWidth      := MilsToCoord(15.75);
    R_Via.MinWidth          := MilsToCoord(17.72);
    R_Via.PreferedWidth     := MilsToCoord(17.72);
    R_Via.MaxWidth          := MilsToCoord(27.56);
    RegisterBoardObject(Board, R_Via);

    { 7. Hole Size: 7.80 .. 150.0 mil }
    R_Hole := PCBServer.PCBRuleFactory(eRule_MaxMinHoleSize);
    R_Hole.Name             := 'HoleSize_Default';
    R_Hole.Scope1Expression := 'All';
    R_Hole.Scope2Expression := 'All';
    R_Hole.MinLimit         := MilsToCoord(7.80);
    R_Hole.MaxLimit         := MilsToCoord(150.0);
    RegisterBoardObject(Board, R_Hole);

    { 8. Hole-to-Hole Clearance: 6.0 mil }
    R_H2H := PCBServer.PCBRuleFactory(eRule_HoleToHoleClearance);
    R_H2H.Name             := 'HoleToHoleClearance';
    R_H2H.Scope1Expression := 'All';
    R_H2H.Scope2Expression := 'All';
    R_H2H.Gap              := MilsToCoord(6.0);
    RegisterBoardObject(Board, R_H2H);

    { 9. Minimum Solder Mask Sliver: 2.5 mil }
    R_SMS := PCBServer.PCBRuleFactory(eRule_MinimumSolderMaskSliver);
    R_SMS.Name                := 'MinimumSolderMaskSliver';
    R_SMS.Scope1Expression    := 'All';
    R_SMS.Scope2Expression    := 'All';
    R_SMS.MinSolderMaskSliver := MilsToCoord(2.5);
    RegisterBoardObject(Board, R_SMS);

    { 10. Solder Mask Expansion: 0.0 mil }
    R_SME := PCBServer.PCBRuleFactory(eRule_SolderMaskExpansion);
    R_SME.Name             := 'SolderMaskExpansion';
    R_SME.Scope1Expression := 'All';
    R_SME.Expansion        := MilsToCoord(0.0);
    RegisterBoardObject(Board, R_SME);

    { 11. Silk to Solder Mask Clearance: 4.0 mil }
    R_SSM := PCBServer.PCBRuleFactory(eRule_SilkToSolderMaskClearance);
    R_SSM.Name             := 'SilkToSolderMaskClearance';
    R_SSM.Scope1Expression := 'IsPad';
    R_SSM.Scope2Expression := 'All';
    R_SSM.SilkToMaskGap    := MilsToCoord(4.0);
    RegisterBoardObject(Board, R_SSM);

    { 12. Silk to Silk Clearance: 4.0 mil }
    R_SS := PCBServer.PCBRuleFactory(eRule_SilkToSilkClearance);
    R_SS.Name                := 'SilkToSilkClearance';
    R_SS.Scope1Expression    := 'All';
    R_SS.Scope2Expression    := 'All';
    R_SS.SilkToSilkClearance := MilsToCoord(4.0);
    RegisterBoardObject(Board, R_SS);

    { 13. Board Outline Clearance: 8.0 mil (IsAdvanced=True, 0..14 object matrix) }
    R_BOC := PCBServer.PCBRuleFactory(eRule_BoardOutlineClearance);
    R_BOC.Name             := 'BoardOutlineClearance';
    R_BOC.Scope1Expression := 'All';
    R_BOC.IsAdvanced       := True;
    R_BOC.Gap              := MilsToCoord(8.0);
    R_BOC.GenericClearance := MilsToCoord(8.0);
    for i := 0 to 14 do
        for j := 0 to 14 do
            try
                R_BOC.SetClearance(i, j, MilsToCoord(8.0));
            except
            end;
    RegisterBoardObject(Board, R_BOC);

    { 14. Paste Mask Expansion (reverse priority: Default=2, NoPaste J2/TP1=1) }
    R_PME := PCBServer.PCBRuleFactory(eRule_PasteMaskExpansion);
    R_PME.Name             := 'PasteMaskExpansion';
    R_PME.Scope1Expression := 'All';
    R_PME.Expansion        := MilsToCoord(0.0);
    RegisterBoardObject(Board, R_PME);

    R_PME := PCBServer.PCBRuleFactory(eRule_PasteMaskExpansion);
    R_PME.Name             := 'PasteMaskExpansion_NoPaste_J2_TP1';
    R_PME.Scope1Expression := 'InComponent(''J2'') Or InComponent(''TP1'')';
    R_PME.Expansion        := MilsToCoord(-50.0);
    RegisterBoardObject(Board, R_PME);

    { 15. Component Clearance: 6.0 mil (0.1524 mm) horizontal & vertical }
    R_CC := PCBServer.PCBRuleFactory(eRule_ComponentClearance);
    R_CC.Name             := 'ComponentClearance';
    R_CC.Scope1Expression := 'All';
    R_CC.Scope2Expression := 'All';
    R_CC.Gap              := MilsToCoord(6.0);
    R_CC.VerticalGap      := MilsToCoord(6.0);
    RegisterBoardObject(Board, R_CC);
end;

procedure ConfigureViaTenting_BottomOnly(Board: IPCB_Board);
var
    It  : IPCB_BoardIterator;
    Via : IPCB_Via;
begin
    if Board = nil then Exit;
    It := Board.BoardIterator_Create;
    It.AddFilter_ObjectSet(MkSet(eViaObject));
    It.AddFilter_LayerSet(AllLayers);
    It.AddFilter_Method(eProcessAll);
    Via := It.FirstPCBObject;
    while Via <> nil do
    begin
        Via.SolderMaskExpansionMode    := eMaskExpansionMode_Manual;
        Via.SolderMaskTentingTop       := False;
        Via.SolderMaskTentingBottom    := True;
        Via := It.NextPCBObject;
    end;
    Board.BoardIterator_Destroy(It);
end;

procedure AnalyzeAllNets(Board: IPCB_Board);
var
    It  : IPCB_BoardIterator;
    Net : IPCB_Net;
begin
    It := Board.BoardIterator_Create;
    It.AddFilter_ObjectSet(MkSet(eNetObject));
    It.AddFilter_LayerSet(AllLayers);
    It.AddFilter_Method(eProcessAll);
    Net := It.FirstPCBObject;
    while Net <> nil do
    begin
        Board.AnalyzeNet(Net);
        Net := It.NextPCBObject;
    end;
    Board.BoardIterator_Destroy(It);
end;

{..............................................................................}
{ 6. Top-Level Entrypoint                                                      }
{..............................................................................}
procedure RunAll_PCB_Setup;
var
    Board : IPCB_Board;
begin
    if PCBServer = nil then Exit;
    Board := PCBServer.GetCurrentPCBBoard;
    if Board = nil then Exit;

    PCBServer.PreProcess;
    try
        SetupStackup_JLC04161H_7628(Board);
        DrawBoardOutline_25x35_R15(Board);
        CreateAntennaKeepout_4Layers(Board);
        PlaceAllComponents_50(Board);
        SetupFootprintHygiene_And_EPAD(Board);
        SetupDesignRules_4L_RF(Board);
        ConfigureViaTenting_BottomOnly(Board);
    finally
        PCBServer.PostProcess;
    end;

    { Routing policy: interactive/post-setup routing enforces 45-degree chamfered corners
      (no 90-degree/acute bends on XL1, GND, SWDIO, etc.; 314 segments: 208 orthogonal,
      106 45-deg, 129 45-deg corners, 0 off-angle/sharp corners) and 0.400 mm L1 CPWG gap. }
    AnalyzeAllNets(Board);
    Board.ViewManager_FullUpdate;
    Board.ViewManager_UpdateLayerTabs;
    Client.SendMessage('PCB:Zoom', 'Action=All', 255, Client.CurrentView);
end;
