; ============================================================================
; Donkey Kong Country 3 (SNES) - World 9: PACIFICA Prototype Patch (v3)
; ============================================================================
; Features:
;   - Main Map (Northern Kremisphere): Water flag in NW Lake ($0140, $01EE)
;     with official golden Area Name banner "PACIFICA".
;   - World 9 ("PACIFICA", $05E5 = 9): Full-screen 256x224 4bpp SNES artwork
;     with 8-frame VBlank DMA animated waterfall (tiles 650..679, VRAM $48A0).
;   - 7 cloned levels + Swanky + Wrinkly + Koins stored in dedicated unused WRAM
;     $1CE0..$1CEF (persisted to SRAM [$D0]+$E0..$EF), 100% isolated from
;     vanilla level progress AND vanilla Koin states ($0697..$06A0):
;       1. DINGY DRAIN-PIPE  (clone of Poisonous Pipeline $3F, custom blue/green palette)
;       2. STORMY SEAS       (clone of Kreeping Klasps     $26)
;       3. SUNKEN SPRUCE     (clone of Swoopy Salvo        $31)
;       4. CLIFFSIDE BLAST   (clone of Criss Kross Cliffs  $4A)
;       5. RIPCURL REEF      (clone of Bazza's Blockade    $35)
;       6. SURF'S UP         (clone of Demolition Drain-Pipe $40)
;       F. BARBOS'S BARRIER  (clone of Barbos's Barrier    $22)
;   - True sequential progression: only Dingy Drain-Pipe starts unlocked;
;     beating each level unlocks the next (and Swanky after Stormy Seas,
;     Wrinkly + bottom lake after Cliffside Blast).
; ============================================================================

!PACIFICA_QUICK_TEST = 0
!PACIFICA_WORLD_ID   = $0009
!PACIFICA_CUSTOM_ID  = $00FF
!PACIFICA_MAIN_NODE  = $0016
!SUNKEN_SPRUCE_WATER_Y = $02E0           ; Exact GBA wy=360 waterline: top of tree & End Flagpole stay dry, entire trunk & underwater maze below are flooded!

; Dedicated 16-byte Pacifica RAM/SRAM progress block (100% unused, PERSISTENT WRAM $06B0..$06BF inside $0632 progress table!)
; Preserved across ALL level/overworld transitions and persisted automatically into SRAM.
!PAC_RAM             = $06B0
!PAC_SLOT_BASE       = (!PAC_RAM-$0632)  ; = $007E (16-bit offset from $0632)
!PAC_WORLD_FLAG      = !PAC_RAM+$00      ; $06B0: World 9 Main Map flag (replaces $0697)
!PAC_LVL1_DINGY      = !PAC_RAM+$01      ; $06B1: Dingy Drain-Pipe ($3F)
!PAC_LVL2_STORMY     = !PAC_RAM+$02      ; $06B2: Stormy Seas ($26)
!PAC_LVL3_SUNKEN     = !PAC_RAM+$03      ; $06B3: Sunken Spruce ($31)
!PAC_LVL4_CLIFFSIDE  = !PAC_RAM+$04      ; $06B4: Cliffside Blast ($4A)
!PAC_LVL5_RIPCURL    = !PAC_RAM+$05      ; $06B5: Ripcurl Reef ($35)
!PAC_LVL6_SURFSUP    = !PAC_RAM+$06      ; $06B6: Surf's Up ($40)
!PAC_BOSS_BARBOS     = !PAC_RAM+$07      ; $06B7: Barbos's Barrier ($22)
!PAC_SWANKY          = !PAC_RAM+$08      ; $06B8: Swanky's Sideshow (World 9)
!PAC_WRINKLY         = !PAC_RAM+$09      ; $06B9: Wrinkly's Save Cave (World 9)
; $06BA..$06BB: zero pad
!PAC_KOIN            = !PAC_RAM+$0C      ; $06BC..$06BD: 2-bit Koin states for levels 1..6
!PAC_SWIM_CAM_TGT    = !PAC_RAM+$0E      ; $06BE: Dynamic swim camera look-ahead target ($9C00 up / $4400 down)

; Custom Area Name IDs ($58..$5F, all outside vanilla $00..$55 with bit 7 clear)
!NAME_PACIFICA        = $58
!NAME_DINGY_DRAINPIPE = $59
!NAME_STORMY_SEAS     = $5A
!NAME_SUNKEN_SPRUCE   = $5B
!NAME_CLIFFSIDE_BLAST = $5C
!NAME_RIPCURL_REEF    = $5D
!NAME_SURFS_UP        = $5E
!NAME_BARBOSS_BARRIER = $5F

; Vanilla DKC3 (USA) addresses (fixed because IgnoreCodeAlignments = !FALSE)
!REG_VMAIN           = $002115
!REG_VMADDL          = $002116
!REG_CGADD           = $002121
!REG_CGDATA          = $002122
!REG_TM              = $00212C
!REG_TS              = $00212D
!REG_MDMAEN          = $00420B
!REG_DMA0_PARAMS     = $004300
!REG_DMA0_SRCL       = $004302
!REG_DMA0_SRCB       = $004304
!REG_DMA0_SIZEL      = $004305

!ADDR_DATA_FFE600    = $FFE600
!ADDR_DATA_B4CFB9    = $B4CFB9
!ADDR_CODE_B4BCCD    = $B4BCCD
!ADDR_DATA_B4CEDB    = $B4CEDB
!ADDR_DATA_B2C7BC    = $B2C7BC
!ADDR_DATA_FD1B03    = $FD1B03
!ADDR_DATA_FD54E9    = $FD54E9
!ADDR_CODE_BB8585    = $BB8585

; ============================================================================
; 1. MAIN MAP NODE 22 (Unused dummy slot at $B4D184 -> Pacifica on Giant North Lake South Coast!)
; ============================================================================
org $B4D184
	; Byte 0: AreaNameID ($58 = "PACIFICA", bit 7 clear -> spawn land flagpole!)
	; Byte 1: Target ($49 = $40 | 9 -> Enter World 9, remapped from $0065 -> $1FE0)
	; Bytes 2-3: X ($0168), Bytes 4-5: Y ($01AE) on south coast of the giant northern lake
	; Bytes 6-9: U=$FF, D=$60 (rev Path $20: walk south down yellow path + wooden ladder to NW Lake boat!), L=$FF, R=$FF
	; Byte 10: Extra ($24 = custom land flag coord hook; bit 6 clear = land node!)
	db !NAME_PACIFICA,$49,$68,$01,$AE,$01,$FF,$60,$FF,$FF,$24

; ============================================================================
; 2. ENGINE HOOKS (Minimal in-place hooks; no vanilla tables relocated)
; ============================================================================

; Hook 2a: World Descriptor lookup ($B4B0C3: ASL ; TAY ; LDX.w DATA_B4CFB9,y)
org $B4B0C3
	JSL.l Pacifica_GetWorldDesc
	NOP

; Hook 2b: Submap Init dispatch ($B4BBDD) -> leaves $B4BBE2 intact
org $B4BBDD
	JML.l Pacifica_Dispatch_Init
	NOP

; Hook 2c: Submap NMI dispatch ($B4BBF7) -> leaves $B4BBFC intact (animates waterfall!)
org $B4BBF7
	JML.l Pacifica_Dispatch_NMI
	NOP

; Hook 2d: Submap Frame Update dispatch ($B4BC11) -> leaves $B4BC16 intact
org $B4BC11
	JML.l Pacifica_Dispatch_Frame
	NOP

; Hook 2e: Flag coordinate pointer lookup ($B4CE6A: LDA DATA_B4CEDB,y ; CLC ; ADC $26)
org $B4CE6A
	JSL.l Pacifica_GetFlagCoordPtr
	NOP
	NOP

; Hook 2f: Water flag proximity check ($B2E702: LDA $05E7 ; BNE $B2E73F)
org $B2E702
	JML.l Pacifica_WaterFlagCheck
	NOP

; Hook 2g: Swimming/boating dock trigger box table ($B2C6AC..$B2C6B5) -> leaves $B2C6B6 RTS
org $B2C6AC
	JSL.l Pacifica_GetDockBoxes
	NOP : NOP : NOP : NOP : NOP : NOP

; Hook 2h: GFX/Tilemap VRAM upload list ($BB8CFC: ASL ; TAY ; LDX DATA_FD1B03,y)
org $BB8CFC
	JSL.l Pacifica_GetUploadList
	NOP

; Hook 2i: BG/FG Palette pointer lookup ($BB8DEA: ASL ; TAX ; LDA.l DATA_FD54E9,x)
org $BB8DEA
	JSL.l Pacifica_GetPalettePtr
	NOP
	NOP

; Hook 2j: Area Name banner string copier ($B4B8D1: ASL ; TAX ; LDA.l $7EA7BA,x)
org $B4B8D1
	JML.l Pacifica_CopyAreaName
	NOP
	NOP

; Hook 2k: New Game SRAM init ($B4BCB9: LDA #$0084 ; TSB $0649 ; RTL)
org $B4BCB9
	JML.l Pacifica_NewGameInit
	NOP : NOP : NOP

; Hook 2l: Overworld progress slot lookup ($B4BA0D: TAY ; LDA.w $0632,y) -> leaves $B4BA11 RTS
; Remaps World 9 Main Map flag ($0065 -> $1CE0), 7 levels ($1CE1..$1CE7),
; Swanky ($005E -> $1CE8), and Wrinkly ($0056 -> $1CE9)
org $B4BA0D
	JSL.l Pacifica_ReadProgressY

; Hook 2m: In-level DK Coin progress write ($BBD520: LDX.w $05B9 ; LDA.w $0632,x)
org $BBD520
	JSL.l Pacifica_GetLevelProgressX_Load
	NOP
	NOP

; Hook 2n: In-level Bonus Coin progress write ($BBD544: LDX.w $05B9 ; ORA.w $0632,x)
org $BBD544
	JSL.l Pacifica_GetLevelProgressX_Ora
	NOP
	NOP

; Hook 2o: End-of-level flagpole progress reads ($BBC85E & $BBC8DE: LDX.w $05B9 ; LDA.w $0632,x)
org $BBC85E
	JSL.l Pacifica_GetLevelProgressX_Load
	NOP
	NOP

org $BBC8DE
	JSL.l Pacifica_GetLevelProgressX_Load
	NOP
	NOP

; Hook 2p: Koin 2-bit state read ($B6A5DC) & write ($B6A604)
; Isolates Pacifica's Koins in $1CEC..$1CED and clamps invalid state 3 -> 0
org $B6A5DC
	JSL.l Pacifica_KoinRead
	RTS

org $B6A604
	JSL.l Pacifica_KoinWrite
	RTS

; Hook 2q: Persist $1CE0..$1CEF into unused SRAM slot bytes [$D0]+$E0..$EF
; Save ($8092CF: LDA $05B5 ; LDY #$00DD ; STA [$D0],y ; REP #$20)
org $8092CF
	JSL.l Pacifica_SaveSRAM
	NOP : NOP : NOP : NOP : NOP : NOP

; Load ($80938E: LDY #$00DD ; LDA [$D0],y ; STA $05B5 ; REP #$20)
org $80938E
	JSL.l Pacifica_LoadSRAM
	NOP : NOP : NOP : NOP : NOP : NOP

; Hook 2r: Disable Poisonous Pipeline's reversed Left/Right controls in World 9 Dingy Drain-Pipe
; ($808A7D: LDA.w #$0200 ; TRB.w $05AF -> followed by BEQ $808AB5)
org $808A7D
	JSL.l Pacifica_CheckRevControls
	NOP
	NOP

; Hook 2s: Start+Select exit level check ($808BA4: LDX.w $05B9 ; LDA.w $0632,x)
org $808BA4
	JSL.l Pacifica_GetLevelProgressX_Load
	NOP
	NOP

; Hook 2t: Night-time sprite palette dimming in World 9 Stormy Seas ($BB99FA: JSL.l CODE_BBBC73)
org $BB99FA
	JSL.l Pacifica_LevelSpriteTint

; Hook 2u: Main Map Path $1F (NW Lake beach -> Pacifica) & Path $20 (Pacifica -> boat) resolution
; Replaces identical 5-byte `ADC.b $1A ; ADC.w $1C4F` at all 3 Bank $B4 path-table lookup sites!
org $B4B862
	JSL.l Pacifica_ResolvePathEntry
	NOP
org $B4B92D
	JSL.l Pacifica_ResolvePathEntry
	NOP
org $B4BA47
	JSL.l Pacifica_ResolvePathEntry
	NOP

; Hook 2v: Main Map tilemap + VRAM patch for the new north path & wooden ladder ($B4C9D8: JSL.l CODE_BB85E5)
org $B4C9D8
	JSL.l Pacifica_MainMap_PatchTiles

; Hook 2w: Expand Main Map Turbo Ski ($C0=4 & $C0=5) upper camera rectangle left edge ($01C8 -> $0100)
; Vanilla Rect 2 only covered X=$01C8..$0300, leaving Pacifica ($0168,$01AE) outside both rects and
; causing the camera to drop/get stuck at the bottom when exiting Pacifica back to the Main Map!
org $FDC412
	db $01,$E0,$00,$30,$02     ; $C0=4 (Turbo Ski) Rect 2: X=$0100..$0300, Y=$0138..$01B8
org $FDC41C
	db $01,$00,$00,$30,$09     ; $C0=5 (Turbo Ski + Krematoa) Rect 2: X=$0100..$0300, Y=$0100..$01B8

; Hook 2x: Sunken Spruce ($05E5=9, $C0=$31/$96) Sprite Spawn Script remapper (Squawks -> Enguarde & No-Sign)
; Replaces LDA.l DATA_FF0040,x (4 bytes) at all 3 level sprite spawn sites in bank $BB.
org $BBA7BA
	JSL.l Pacifica_LookupSpriteScript
org $BBA826
	JSL.l Pacifica_LookupSpriteScript
org $BBA891
	JSL.l Pacifica_LookupSpriteScript

; Hook 2y: Sunken Spruce ($05E5=9, $C0=$31) Master Water Level Init (inside CODE_BBA0DB default branch)
org $BBA121
	JSL.l Pacifica_WaterInitHook
	BCS.b +
	RTS
	NOP : NOP : NOP : NOP : NOP : NOP
+
warnpc $BBA12E

; Hook 2z: Sunken Spruce ($05E5=9, $C0=$31/$97/$98) Per-Frame swimming physics, splashes & rising underwater bubbles
org $B3BF9E
	JSL.l Pacifica_SwoopyFrameHook

; Hook 2aa: Sunken Spruce ($05E5=9, $C0=$31/$97/$98) Underwater HDMA init (end of CODE_B3EFA0)
org $B3F06A
	JSL.l Pacifica_SunkenHDMA_Init
	NOP : NOP
warnpc $B3F070

; Hook 2ab: Sunken Spruce ($05E5=9, $C0=$31/$97/$98) Per-NMI waterline HDMA update (end of CODE_B38259)
org $B382E3
	REP.b #$20
	JSL.l Pacifica_SunkenNMI_Hook
	NOP : NOP
warnpc $B382EB

; Hook 2an: Sunken Spruce ($05E5=9, $C0=$31/$97/$98) Mode 7 stride-80 BG1 scroll (replaces Mode 4 JSL CODE_B7C726)
org $B3BF9A
	JSL.l Pacifica_SunkenScrollHook
warnpc $B3BF9E

; Hook 2ao: Sunken Spruce ($05E5=9, $C0=$31/$97/$98) Dynamic 4-trunk BG2 window masks (WH0..WH3)
org $B3C0F4
	JML.l Pacifica_SunkenWindowsHook
	NOP
warnpc $B3C0F9

; Hook 2ap: Sunken Spruce ($05E5=9, $C0=$31/$97/$98) Custom 4-trunk sprite priority callback ($18B1/$18B3)
; Replaces $BB9EE1..$BB9EEC (12 bytes) inside CODE_BB9EDC; leaves JMP.w CODE_BB9C32 at $BB9EED intact.
org $BB9EE1
	JSL.l Pacifica_InitTrunkPriority
	BRA.b +
	NOP #6
+
warnpc $BB9EED

; Hook 2ae: Ripcurl Reef ($05E5=9, $C0=$35) Strong alternating left<->right current + celeste leaf particles
; Replaces JSL.l CODE_BB85BB (4 bytes) inside CODE_B3B253 ($0773=$16, Bazza's Blockade per-frame loop).
org $B3B26D
	JSL.l Pacifica_RipcurlFrameHook

; Hook 2af: Ripcurl Reef ($05E5=9, $C0=$35) Replace 7 water bubble VRAM tiles ($00E0 B) with celeste leaf GFX
; Replaces $BBA17B..$BBA18C (18 bytes) inside CODE_BBA154; exits in 8-bit A (M=1) right at $BBA18D.
org $BBA17B
	JSL.l Pacifica_WaterTilesDMA
	BRA.b +
	NOP #12
+
warnpc $BBA18D

; Hook 2ag: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) Custom Level Headers (Main + BR1 + BR2)
; Replaces LDA.w DATA_FD0000,y : TAY (4 bytes) inside CODE_BB97B1.
org $BB97C6
	JSL.l Pacifica_LevelHeaderHook
warnpc $BB97CA

; Hook 2ah: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) Custom Tilemap Descriptor (reuses vanilla DrainPipe GFX/Map32/Col)
; Replaces LDX.w DATA_B7B01B,y : LDA.w DATA_B7B01B+2,y (6 bytes) inside CODE_B7F28D.
org $B7F293
	JSL.l Pacifica_TilemapDescHook
	NOP : NOP
warnpc $B7F299

; Hook 2ai: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) Custom SpriteData loader 1
; Replaces ASL : TAY : LDA.w DATA_FE0000,y (5 bytes) inside CODE_BBA3D6.
org $BBA41D
	JSL.l Pacifica_SpriteDataHook_Y
	NOP
warnpc $BBA422

; Hook 2aj: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) Custom SpriteData loader 2
; Replaces LDA.l DATA_FE0000,x (4 bytes) inside CODE_BBA647.
org $BBA64C
	JSL.l Pacifica_SpriteDataHook_X
warnpc $BBA650

; Hook 2ak: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) Custom BananaFormations loader
; Replaces $B7E507..$B7E518 (18 bytes) inside CODE_B7E49C.
org $B7E507
	JSL.l Pacifica_BananaDataHook
	BRA.b +
	NOP #12
+
warnpc $B7E519

; Hook 2al: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) 3-tier GBA water level in Main + 2-tier in BR1 + dry in BR2
; Replaces JSL.l CODE_B78000 (4 bytes) inside CODE_B3C243 ($19) and CODE_B3C262 ($23).
org $B3C25C
	JSL.l Pacifica_DingyWaterHook
warnpc $B3C260
org $B3C27B
	JSL.l Pacifica_DingyWaterHook
warnpc $B3C27F

; Hook 2am: Dingy Drain-Pipe ($05E5=9, $C0=$3F/$94/$95) Full-room free-scroll camera bounds (replaces Poisonous boxes)
; Replaces TXA : LDX.w #$0000 (4 bytes) inside CODE_B7D4B1.
org $B7D516
	JSL.l Pacifica_CameraBoundsHook
warnpc $B7D51A

; Hook 2ao ($BB8DF8 & $BB9651): Sprite palette pointer redirect for Ripcurl Reef ($35/$64) green+brown Lurchins.
; Replaces LDA.l DATA_FD3201,x (4 bytes) in CODE_BB8DF4 and CODE_BB9644.
org $BB8DF8
	JSL.l Pacifica_SpritePalHook
warnpc $BB8DFC

org $BB9651
	JSL.l Pacifica_SpritePalHook
warnpc $BB9655

; Hook 2ap ($B2B6F2): Despawn Toboggan (ski + hook + backwall) on dismount at end of Surf's Up ski zone.
; Replaces JSL.l CODE_BBAB52 (4 bytes) in CODE_B2B6EE (only reached when $5E,x == 0).
org $B2B6F2
	JSL.l Pacifica_TobogganDespawnHook
warnpc $B2B6F6

; Hook 2aq ($B3C2A3..$B3C2B4): BR1 Surf's Up ($70) no poison-reverse controls inside CODE_B3C29B.
; Replaces vanilla 18 bytes ($B3C2A3..$B3C2B4) after JSR CODE_B3CADC.
org $B3C2A3
	JSL.l Pacifica_DrainPipeWaterPost
	NOP #14
warnpc $B3C2B5

; Hook 2ar & 2as ($B3C39C & $B3C3AC): Surf's Up ($40) Mode 8 Toboggan + low water splashes
; Replaces JSL.l CODE_BB8582 ($B3C39C) and JSL.l CODE_B78000 ($B3C3AC) inside CODE_B3C396 ($15).
org $B3C39C
	JSL.l Pacifica_SurfsUpPrePhysicsHook
warnpc $B3C3A0
org $B3C3AC
	JSL.l Pacifica_SurfsUpPostPhysicsHook
warnpc $B3C3B0

; Hook 2at ($B3C2C4..$B3C2CA): Align DrainPipe BG2/BG3 frothy water-surface V-scroll to dynamic $050F in World 9 Dingy ($3F/$94)
; Replaces LDA.w $1973 : CLC : ADC.w #$000C (7 bytes: AD 73 19 18 69 0C 00) at start of CODE_B3C2C4.
org $B3C2C4
	JSL.l Pacifica_WaterVScrollHook
	NOP : NOP : NOP
warnpc $B3C2CB

; Hook 2au ($B39656..$B3967F): Replace Poisonous Pipeline's 7 hardcoded shaft windows ($0160..$0A60, 42 bytes) in CODE_B39637
; with Dingy Drain-Pipe's exact per-row open-pipe X-spans (and empty windows in Surf's Up $40).
org $B39656
	JSL.l Pacifica_DingyWaterWinHook
	BRA.b +
	NOP #36
+
warnpc $B39680

; Hook 2av ($B89F85..$B89F89): In World 9 Dingy ($3F/$94), exit swimming into normal falling
; if draining water drops >= 6 px below Kong while in mid-air (replaces LDA.b $28,x : AND.w #$0101).
org $B89F85
	JSL.l Pacifica_SwimExitAirHook
	NOP
warnpc $B89F8A

; Hook 2aw ($B9B97C..$B9B981): Bonus Coin already-collected check (LDX.w $05B9 : AND.w $0632,x)
org $B9B97C
	JSL.l Pacifica_GetLevelProgressX_And
	NOP : NOP
warnpc $B9B982

; Hook 2ax ($808EA8, $808EBE, $BBD142): Redirect 32-byte RNG shuffle buffer ($06AF..$06CE -> $7E1CE0..$7E1CFF)
; in World 9 so Stormy Seas BR1 GreenBananaSpawner never overwrites !PAC_RAM ($06B0..$06BF)!
org $808EA8
	JSL.l Pacifica_RNGInit_Hook
	RTS
warnpc $808EAD

org $808EBE
	JSL.l Pacifica_RNGNext_Hook
	RTS
warnpc $808EC3

org $BBD142
	JSL.l Pacifica_GreenBanMiss_Hook
	NOP #5
warnpc $BBD14B

; Hook 2ay ($B3A6F7): Breakable cracked pier plank ($15E6=1) for World 9 Stormy Seas ($26)
; Replaces LDA.w $15E6 : BEQ.b CODE_B3A75E (5 bytes: AD E6 15 F0 62).
org $B3A6F7
	JML.l Pacifica_StormyPlankHook
	NOP
warnpc $B3A6FC

; Hook 2az: Progression Rebalance (98 Bonus Coins / 47 DK Coins / Kaos Kore Dual-Boss + Turbo Ski Gate)
; 1) HUD & Counter Caps (DATA_BBD4B7): 41 -> 47 DK Coins ($002F), 85 -> 98 Bonus Coins ($0062)
org $BBD4CD
	dw $002F
warnpc $BBD4CF
org $BBD4DD
	dw $0062
warnpc $BBD4DF
org $BBD50D
	dw $0062
warnpc $BBD50F

; 2) Boomer's Bomb Shelter (Krematoa): 18 / 18 / 18 / 18 / 26 Bonus Coins (= 98 total)
org $B2DE3D
	db $62,$50,$3E,$2C,$1A,$00  ; Remaining Bonus Coins table: 98, 80, 62, 44, 26, 0
warnpc $B2DE43

org $B496E6
	JSL.l Pacifica_BoomerText_B496E6
	NOP #2                      ; Replaces LDA.w $05CB : CMP.w #$0055 -> patches text & compares #$0062 (98)
warnpc $B496EC

org $B49709
	JSL.l Pacifica_BoomerText_B49709
	NOP #2                      ; Replaces LDA.w $1C9B : CMP.w #$0500 -> patches text early
warnpc $B4970F

org $B49857
	dw $0012                    ; First 4 Krematoa levels cost 18 Bonus Coins (was $000F = 15)
warnpc $B49859

org $B49862
	dw $001A                    ; 5th Krematoa level (Rocket Rush) costs 26 Bonus Coins (was $0019 = 25)
warnpc $B49864

org $B498B9
	db $EE,$EE,$EE,$EE,$E6,$9D  ; Negative 8-bit costs: -18, -18, -18, -18, -26, -99
warnpc $B498BF

; 3) Funky's Rentals Gyrocopter: 41 -> 47 DK Coins ($002F)
org $B484A6
	dw $002F                    ; Remaining count & post-intro unlock check (47 - $05CF)
warnpc $B484A8

org $B484D5
	dw $002F
	db $90                      ; BCC.b CODE_B484E1 (unlock if $05CF >= 47)
warnpc $B484D8

; 4) Kaos Kore (World 7) Cliff Explosion Gate:
;    Requires Razor Ridge boss ($0694 & $02) AND Pacifica Barbos ($06B7 & $02) defeated,
;    AND Turbo Ski driven into the water bay directly in front of the Kaos Kore cliff.
org $B4C9A0
	; On Main Map Init, only pre-open Kaos Kore if it was ALREADY exploded ($05FD & $0800).
	LDA.w #$0800
	BIT.w $05FD
	db $F0,$27                  ; BEQ.b $B4C9CF (keep cliff intact until triggered by Turbo Ski)
	db $80,$0E                  ; BRA.b $B4C9B8 (apply open-cliff tilemap patch #6 + clear wall)
	padbyte $EA
	pad $B4C9B8
warnpc $B4C9B8

org $B4CB49
	JSL.l Pacifica_MainMapKaosKoreGate  ; Replaces JSL.l CODE_B7B009 (runs every Main Map frame)
warnpc $B4CB4D

org $B4CBD5
	RTS                         ; After live $1D39 countdown hits 0, return cleanly without re-spawning $0208/$0210
warnpc $B4CBD6

; ============================================================================
; 3. BANK $B4 DATA (Unused GarbageData $B4FEA2..$B4FFFF = 350 bytes)
; ============================================================================
org $B4FEA2

Pacifica_WorldDesc:
	dw !PACIFICA_CUSTOM_ID     ; +0: GFX/Tilemap Upload List ID (Pacifica_UploadList)
	dw $002D                   ; +2: PPU Mode 1 setup (same base as Razor Ridge)
	dw !PACIFICA_CUSTOM_ID     ; +4: Palette ID (Pacifica_Palette)
	dw Pacifica_Nodes          ; +6: Node table
	dw Pacifica_Paths          ; +8: Path table

Pacifica_MainMapFlagCoord:
	dw $0168,$01AA             ; Land flagpole on south coast of giant northern lake (aligned with wooden ladder + path!)

Pacifica_FlagCoords:
	dw $0000,$0000             ; $00: unused
	dw $00B4,$0042             ; $04: Node 1 (Dingy Drain-Pipe)
	dw $0052,$002E             ; $08: Node 3 (Stormy Seas)
	dw $002C,$0055             ; $0C: Node 5 (Sunken Spruce - planted on the stacked logs!)
	dw $0062,$0070             ; $10: Node 6 (Cliffside Blast)
	dw $004A,$80C6             ; $14: Node 8 (Ripcurl Reef - water flag)
	dw $009A,$80C4             ; $18: Node 9 (Surf's Up - water flag)
	dw $00D4,$80BE             ; $1C: Node 10 (Barbos's Barrier - water flag)

Pacifica_Nodes:
	; Format: NameFlag, Target, X(u16), Y(u16), Up(+6), Down(+7), Right(+8), Left(+9), Extra(+10)
	; Note: Bit 7 ($80) on a direction locks movement until current node is cleared.
	; Node 0: Exit to Northern Kremisphere (right trail edge; enter by walking LEFT)
	db $00,$FF,$F6,$00,$5A,$00,$FF,$FF,$FF,$01,$00
	; Node 1: DINGY DRAIN-PIPE -> clone of Poisonous Pipeline ($3F, SRAM $1CE1)
	db !NAME_DINGY_DRAINPIPE,$3F,$B0,$00,$4A,$00,$82,$FF,$41,$82,$04
	; Node 2: O - Barnacle's Cabin ($07)
	db $89,$07,$7A,$00,$34,$00,$FF,$42,$42,$03,$00
	; Node 3: STORMY SEAS -> clone of Kreeping Klasps ($26, SRAM $1CE2)
	db !NAME_STORMY_SEAS,$26,$54,$00,$38,$00,$FF,$85,$43,$84,$08
	; Node 4: S - Swanky's Sideshow ($02, SRAM $1CE8)
	db $87,$02,$2B,$00,$34,$00,$FF,$FF,$44,$FF,$00
	; Node 5: SUNKEN SPRUCE -> clone of Swoopy Salvo ($31, SRAM $1FE3) [on the stacked logs]
	db !NAME_SUNKEN_SPRUCE,$31,$30,$00,$56,$00,$45,$86,$86,$45,$0C
	; Node 6: CLIFFSIDE BLAST -> clone of Criss Kross Cliffs ($4A, SRAM $1CE4)
	db !NAME_CLIFFSIDE_BLAST,$4A,$5A,$00,$76,$00,$46,$87,$FF,$46,$10
	; Node 7: Cr - Wrinkly's Save Cave ($00, SRAM $1FE9) [lowered onto stone steps in front of cave!]
	db $83,$00,$14,$00,$97,$00,$FF,$08,$08,$FF,$00
	; Node 8: RIPCURL REEF -> clone of Bazza's Blockade ($35, SRAM $1CE5) [water node]
	db !NAME_RIPCURL_REEF,$35,$4A,$00,$C6,$00,$FF,$FF,$FF,$FF,$D4
	; Node 9: SURF'S UP -> clone of Demolition Drain-Pipe ($40, SRAM $1CE6) [water node]
	db !NAME_SURFS_UP,$40,$9A,$00,$C4,$00,$FF,$FF,$FF,$FF,$D8
	; Node 10: BARBOS'S BARRIER -> clone of Barbos's Barrier ($22, SRAM $1CE7) [water node]
	db !NAME_BARBOSS_BARRIER,$22,$D4,$00,$BE,$00,$FF,$FF,$FF,$FF,$DC
	db $FF,$FF

Pacifica_Paths:
	; Format: dw (RevDest<<8)|FwdDest, StartPtr, EndPtr
	dw $8001,Pacifica_WP_0_1,Pacifica_WP_0_1_End           ; Path 01: Node 0 <-> Node 1 (rev exits world)
	dw $0102,Pacifica_WP_1_2,Pacifica_WP_1_2_End           ; Path 02: Node 1 <-> Node 2 (Barnacle)
	dw $0203,Pacifica_WP_2_3,Pacifica_WP_2_3_End           ; Path 03: Node 2 <-> Node 3 (Stormy Seas)
	dw $0304,Pacifica_WP_3_4,Pacifica_WP_3_4_End           ; Path 04: Node 3 <-> Node 4 (Swanky)
	dw $0305,Pacifica_WP_3_5,Pacifica_WP_3_5_End           ; Path 05: Node 3 <-> Node 5 (Sunken Spruce)
	dw $0506,Pacifica_WP_5_6,Pacifica_WP_5_6_End           ; Path 06: Node 5 <-> Node 6 (Cliffside Blast)
	dw $0600,Pacifica_WP_6_W,Pacifica_WP_6_W_End           ; Path 07: Node 6 -> splash into lake
	dw $0700,Pacifica_WP_7_W,Pacifica_WP_7_W_End           ; Path 08: Node 7 -> splash into lake
	dw $0600,Pacifica_WP_6_W,Pacifica_WP_6_W_Shore         ; Path 09 (rev $49): Main stairs dock -> Node 6
	dw $0700,Pacifica_WP_7_W,Pacifica_WP_7_W_Shore         ; Path 0A (rev $4A): Left stairs dock -> Node 7

Pacifica_WP_0_1:
	db $DD,$5A,$C9,$52
Pacifica_WP_0_1_End:

Pacifica_WP_1_2:
	db $98,$42,$88,$38
Pacifica_WP_1_2_End:

Pacifica_WP_2_3:
	db $66,$34
Pacifica_WP_2_3_End:

Pacifica_WP_3_4:
	db $3D,$38
Pacifica_WP_3_4_End:

Pacifica_WP_3_5:
	db $3D,$38,$33,$44,$30,$4E
Pacifica_WP_3_5_End:

Pacifica_WP_5_6:
	db $44,$62,$50,$6E
Pacifica_WP_5_6_End:

Pacifica_WP_6_W:
	db $58,$88,$4E,$96,$42,$A4,$3E,$B2
Pacifica_WP_6_W_Shore:
	db $00,$F9,$FF,$06,$00
Pacifica_WP_6_W_End:

Pacifica_WP_7_W:
	db $1B,$A0,$21,$A9,$24,$B2
Pacifica_WP_7_W_Shore:
	db $00,$F9,$FF,$06,$00
Pacifica_WP_7_W_End:

; Main Map Path $1F (NW Lake beach dock -> telescopic stairs -> standard path -> Node 22 Pacifica)
; and Path $20 (rev $60: Node 22 Pacifica -> standard path -> telescopic stairs -> hop back in boat!)
MainMap_Path1F:
	dw $0016,MainMap_WP_Pac_Shore,MainMap_WP_Pac_End
MainMap_Path20:
	dw $0016,MainMap_WP_Pac_Water,MainMap_WP_Pac_End

MainMap_WP_Pac_Water:
	db $00,$F9,$FF,$10,$00     ; Hop back into Turbo Ski / Boat in NW Lake
MainMap_WP_Pac_Shore:
	db $00,$68,$01,$DE,$01     ; Foot of wooden ladder at NW Lake cove ($0168,$01DE)
	db $00,$68,$01,$CC,$01     ; Climbing wooden ladder ($0168,$01CC)
	db $00,$68,$01,$BC,$01     ; Walking north along extended yellow path ($0168,$01BC)
MainMap_WP_Pac_End:

warnpc $B4FFFF

; ============================================================================
; 4. BANK $B2 DATA (Unused GarbageData $B2FCAB..$B2FFFF = 853 bytes)
; ============================================================================
org $B2FCAB

Pacifica_DockBoxes:
	; Format: dw minX, minY, maxX, maxY, approachAngle, pathID
	; Main cliff stairs dock (swim UP into stairs -> climbs to Node 6 via rev Path 09)
	dw $0034,$00AC,$0048,$00B8,$0000,$0049
	; Left cave stairs dock (swim UP into stairs -> climbs to Node 7 Wrinkly via rev Path 0A)
	dw $001A,$00AC,$002C,$00B8,$0000,$004A
	dw $0000

; Extended Main Map (World 0) dock table: all 12 vanilla docks + NW Lake beach dock for Pacifica (Path $1F)!
MainMap_DockBoxes:
	dw $01FF,$0266,$0225,$0278,$0380,$8000
	dw $01B9,$0297,$01C2,$029B,$0000,$004E
	dw $027F,$02D2,$0289,$02E0,$0100,$000F
	dw $01F6,$0210,$0200,$021C,$0100,$0012
	dw $01C7,$019F,$01D4,$0202,$0000,$0010
	dw $01F0,$01DF,$01FB,$01E2,$0000,$0011
	dw $0242,$017F,$0250,$0181,$0000,$0013
	dw $0284,$0147,$0298,$014A,$0000,$001C
	dw $0169,$0230,$017D,$0232,$0000,$0016
	dw $0134,$01E0,$0147,$01E2,$0000,$0017
	dw $026F,$0268,$0278,$0270,$0000,$0018
	dw $02A5,$021F,$02B0,$0222,$0000,$001D
	; New dock right at the foot of Pacifica's wooden ladder (NE cove of NW Lake, tx=12..13!)
	dw $015A,$01DA,$0172,$01EC,$0000,$001F
	dw $0000

warnpc $B2FFFF

; (Pacifica_WaterfallAnim moved to Bank $C0 $C0CB99..$C0EE98 inside unused DATA_80CB99.bin
;  to keep Bank $FE $FE9406..$FEB7FF 100% free for World 9 sprite tables!)

; ============================================================================
; 6. BANK $FD DATA (Unused GarbageData $FDE815..$FDFFFF = 6,123 bytes)
; ============================================================================
org $FDE815

Pacifica_UploadList:
	; Common overworld sprites (flags, Kong icons, etc.)
	db ((!ADDR_DATA_FFE600>>16)&$3F)|$00          : dw !ADDR_DATA_FFE600,$1C00,$0400
	; Raw uncompressed Pacifica 4bpp BG1 tiles (680 tiles = $5500 bytes -> VRAM $2000)
	db ((Pacifica_GFX>>16)&$3F)|$00               : dw Pacifica_GFX,$2000,$5500
	; Raw uncompressed Pacifica BG1 tilemap (32x28 = $0700 bytes -> VRAM $6C00)
	db ((Pacifica_Tilemap>>16)&$3F)|$00           : dw Pacifica_Tilemap,$6C00,$0700
	; Raw uncompressed 100% lossless image.png BG2 water tiles: Part 1 (220 tiles = $1B80 -> VRAM $5000)
	db ((Pacifica_BG2_GFX_Part1>>16)&$3F)|$00     : dw Pacifica_BG2_GFX_Part1,$5000,$1B80
	; Raw uncompressed 100% lossless image.png BG2 water tiles: Part 2 (196 tiles = $1880 -> VRAM $5DC0)
	db ((Pacifica_BG2_GFX_Part2>>16)&$3F)|$00     : dw Pacifica_BG2_GFX_Part2,$5DC0,$1880
	; Raw uncompressed Pacifica BG2 water tilemap (32x28 = $0700 bytes -> VRAM $7400)
	db ((Pacifica_BG2_Tilemap>>16)&$3F)|$00       : dw Pacifica_BG2_Tilemap,$7400,$0700
	db $00

org $FDE900
Pacifica_Palette:
	incbin "../assets/Pacifica_Palette.bin"

org $FDEA00
DingyDrainPipe_Palette:
	; World 9 Level 1: blue metallic pipes + green water (overrides palID $3D)
	incbin "../assets/DingyDrainPipe_Palette.bin"

org $FDEB00
StormySeas_Palette:
	; World 9 Level 2: night sky + dark blue ocean water (overrides palID $62)
	incbin "../assets/StormySeas_Palette.bin"

org $FDEC00
SunkenSpruce_Palette:
	; World 9 Level 3: blue/teal underwater BG + warm brown trees (overrides palID $68)
	incbin "../assets/SunkenSpruce_Palette.bin"

org $FDED00
CliffsideBlast_Palette:
	; World 9 Level 4: dawn sky + brown cliff rocks + vines/flowers (overrides palID $6C)
	incbin "../assets/CliffsideBlast_Palette.bin"

org $FDEE00
RipcurlReef_Palette:
	; World 9 Level 5: sky-blue BG + deep navy/pink/violet coral reef (overrides palID $2C)
	incbin "../assets/RipcurlReef_Palette.bin"

org $FDEF00
SurfsUp_Palette:
	; World 9 Level 6: yellow background + very dark purple rocks (overrides palID $28)
	incbin "../assets/SurfsUp_Palette.bin"

org $FDF000
Pacifica_BG2_Tilemap:
	; 32x28 BG2 water tilemap (Palette 1 -> 1,792 B = $0700 -> VRAM $7400)
	incbin "../assets/Pacifica_BG2_Tilemap.bin"

org $FDF700
Pacifica_MainMapPath:
	; 12 unique organically integrated 4bpp tiles (384 B = 12x32 B) for tx=12..13, ty=22..27:
	;   ty=22..24 (Pal 5): winding sunlit dirt trail blended onto original olive hillside
	;   ty=25..27 (Pal 4): weathered oak cliff ladder blended onto original cliff rock & curved water
	incbin "../assets/Pacifica_MainMapPath.bin"

Pacifica_MainMapPath_VRAM:
	; Destination VRAM word addresses ($2000 + tid*16) for the 12 slots:
	; 1022, 1023, 257 (freed by overwrite), + 9 lowest-RMSE single-use opaque duplicates
	dw $5FE0,$5FF0,$3010,$4D10,$2430,$5C30
	dw $5390,$4910,$4DC0,$5C40,$4830,$4840

org $FDF900
Pacifica_RipcurlLeavesGFX:
	; 7 custom 8x8 4bpp tumbling celeste leaf tiles (224 B = $00E0 B, colors 6..9 only)
	incbin "../assets/RipcurlReef_LeavesGFX.bin"

; Dingy Drain-Pipe Level Headers (Bank $FD GarbageData $FDFA00..$FDFFFF)
org $FDFA00
Pacifica_DingyMain_Header:
	; Exact clone of DATA_FD0C0D structure with GBA Dingy Drain-Pipe entrances, water ($042D), and BR1/BR2 exits
	dw $0001 : db $19 : dw $1A32 : db $00,$3D,$01 : dw $000C : db $00 : dw $0000,$042D
	db $00 : dw $020B,$0211    ; Entrance 0: Start (GBA 200,205)
	db $00 : dw $04DB,$0690    ; Entrance 1: Checkpoint (GBA 740,1068)
	db $00 : dw $05CC,$0B94    ; Entrance 2: Return from BR1 (GBA 921,2031)
	db $00 : dw $03D0,$0495    ; Entrance 3: Return from BR2 (GBA 540,688)
	db $00 : dw $0A78,$0C59    ; Entrance 4: End Flagpole (GBA 1818,2179)
	db $FF
	dw $0294,$0395,$FFFF       ; Bonus #1 -> $94 (ret Ent 2); Bonus #2 -> $95 (ret Ent 3)
	dw $FFFF

Pacifica_DingyBR1_Header:
	; BR1 Dingy Drain-Pipe: Collect 55 Stars ($5503), 40s, Arch $1A32 (Mode 9), Room 1, Palette $3D, water $01C0
	dw $0002,$5503 : db $03 : dw $1A32 : db $01,$3D,$00 : dw $0000 : db $00 : dw $0000,$01C0
	db $00 : dw $0127,$01B5    ; Entrance 0 (GBA 29,136)
	db $FF
	dw $FFFF

Pacifica_DingyBR2_Header:
	; BR2 Dingy Drain-Pipe: Collect 40 Stars ($4003), 35s, Arch $1A32 (Mode 9), Room 2, Palette $3D, dry ($8000)
	dw $0002,$4003 : db $03 : dw $1A32 : db $02,$3D,$00 : dw $0000 : db $00 : dw $0000,$8000
	db $00 : dw $020C,$0298    ; Entrance 0 (GBA 201,306)
	db $FF
	dw $FFFF

; Stormy Seas Level Headers (World 9 Level 2: $26 Main, $68 BR1, $69 BR2 -> Pier Mode 0, Palette $62, water $000A)
Pacifica_StormyMain_Header:
	; Exact clone of DATA_FD06E5 structure with GBA Stormy Seas entrances, water ($000A -> $0298), and BR1/BR2 exits
	dw $0001 : db $0F : dw $19F0 : db $00,$62,$00 : dw $0003 : db $00 : dw $0000,$000A
	db $00 : dw $013C,$0229    ; Entrance 0: Start (GBA 45,220, plank $0229)
	db $00 : dw $10DD,$01F9    ; Entrance 1: Checkpoint (GBA 3046,181, plank $01F9)
	db $40 : dw $0F30,$018D    ; Entrance 2: Return from BR1 (dx=0, dy=-$28 above ReturnBarrel $0152)
	db $40 : dw $25E0,$0160    ; Entrance 3: Return from BR2 (dx=0, dy=-$28 above ReturnBarrel $0154)
	db $00 : dw $2973,$0244    ; Entrance 4: End Flagpole (GBA 7766,243)
	db $FF
	dw $0268,$0369,$FFFF       ; Bonus #1 -> $68 (ret Ent 2); Bonus #2 -> $69 (ret Ent 3)
	dw $FFFF

Pacifica_StormyBR1_Header:
	; BR1 Stormy Seas: Grab 15 Green Bananas ($1504), 30s, Room 1, Palette $62, water $000A
	dw $0002,$1504 : db $03 : dw $19F0 : db $01,$62,$00 : dw $0000 : db $00 : dw $0000,$000A
	db $00 : dw $0183,$025D    ; Entrance 0 (GBA 98,214 +64y)
	db $FF
	dw $FFFF

Pacifica_StormyBR2_Header:
	; BR2 Stormy Seas: Find the Coin ($0101), 15s, Room 2, Palette $62, water $000A
	dw $0002,$0101 : db $03 : dw $19F0 : db $02,$62,$00 : dw $0000 : db $00 : dw $0000,$000A
	db $00 : dw $0121,$0263    ; Entrance 0 (GBA 25,170 +128y)
	db $FF
	dw $FFFF

; Sunken Spruce Level Headers (World 9 Level 3: $31 Main, $97 BR1, $98 BR2 -> Forest Mode 7, Palette $68, water $02E0)
Pacifica_SunkenMain_Header:
	; Exact clone of DATA_FD0932 structure with GBA Sunken Spruce entrances, $0777=$0201 (ropes enabled!), and BR1/BR2 exits
	dw $0001 : db $0B : dw $1A06 : db $00,$68,$02 : dw $0801 : db $12 : dw $0000,$0201
	db $00 : dw $0241,$0187    ; Entrance 0: Start (GBA 241,101 - dry treetop)
	db $00 : dw $0480,$099D    ; Entrance 1: Checkpoint (GBA 720,1661 - underwater)
	db $00 : dw $0511,$0665    ; Entrance 2: Return from BR1 (GBA 829,995 - underwater)
	db $00 : dw $0450,$0273    ; Entrance 3: Return from BR2 (GBA 684,284 - dry trunk)
	db $00 : dw $052C,$019B    ; Entrance 4: End Flagpole (GBA 819,116 shifted +40px onto open branch)
	db $FF
	dw $0297,$0398,$FFFF       ; Bonus #1 -> $97 (ret Ent 2); Bonus #2 -> $98 (ret Ent 3)
	dw $FFFF

Pacifica_SunkenBR1_Header:
	; BR1 Sunken Spruce: Collect 70 Stars ($7003), 40s, Room 1, Palette $68, $0760=$12 (Trunk Priority)
	dw $0002,$7003 : db $02 : dw $1A06 : db $01,$68,$01 : dw $0000 : db $12 : dw $0000,$0000
	db $00 : dw $017D,$02B1    ; Entrance 0 (GBA 94,325)
	db $FF
	dw $FFFF

Pacifica_SunkenBR2_Header:
	; BR2 Sunken Spruce: Find the Coin ($0101), 30s, Room 2, Palette $68, $0760=$12 (Trunk Priority)
	dw $0002,$0101 : db $02 : dw $1A06 : db $02,$68,$01 : dw $0000 : db $12 : dw $0000,$0000
	db $00 : dw $01EC,$040D    ; Entrance 0: left side of branch right outside left trunk so Bonus Coin B is visible!
	db $FF
	dw $FFFF

PacificA_SunkenBR2_Header_End_Marker:
; Cliffside Blast Level Headers (World 9 Level 4: $4A Main, $99 BR1, $9A BR2 -> Mountain Mode 4, Palette $6C)
Pacifica_CliffMain_Header:
	; Exact clone of DATA_FD0E2F ($4A) structure with GBA Cliffside Blast entrances and BR1/BR2 exits ($0777 bit 0 = ropes)
	dw $0001 : db $21 : dw $194B : db $00,$6C,$03 : dw $001B : db $11 : dw $0000,$0003
	db $00 : dw $01AF,$1FC4    ; Entrance 0: Start
	db $00 : dw $01F1,$0F58    ; Entrance 1: Checkpoint
	db $00 : dw $0383,$15D0    ; Entrance 2: Return from BR1
	db $00 : dw $0321,$01AB    ; Entrance 3: Return from BR2
	db $00 : dw $0393,$0235    ; Entrance 4: End Flagpole
	db $FF
	dw $0299,$039A,$FFFF       ; Bonus #1 -> $99 (ret Ent 2); Bonus #2 -> $9A (ret Ent 3)
	dw $FFFF

Pacifica_CliffBR1_Header:
	; BR1 Cliffside Blast: Collect 22 Stars ($2203), 35s, Room 1, Palette $6C ($0777=$0003 enables ropes!)
	dw $0002,$2203 : db $02 : dw $194B : db $01,$6C,$00 : dw $000F : db $00 : dw $0000,$0003
	db $00 : dw $014B,$0305    ; Entrance 0
	db $FF
	dw $FFFF

Pacifica_CliffBR2_Header:
	; BR2 Cliffside Blast: Find the Coin ($0101), 25s, Room 2, Palette $6C ($0777=$0003 enables ropes!)
	dw $0002,$0101 : db $02 : dw $194B : db $02,$6C,$00 : dw $001B : db $00 : dw $0000,$0003
	db $00 : dw $0145,$0184    ; Entrance 0
	db $FF
	dw $FFFF

Pacifica_RipcurlMain_Header:
	; Main Ripcurl Reef ($35): Type $0001, Terrain $06, Arch $191F, Room 0, Palette $2C, Exits link to $64/$65 & vanilla Exit Room $1A
	dw $0001 : db $06 : dw $191F : db $00,$2C,$01 : dw $0006 : db $00 : dw $0000,$0200
	db $00 : dw $0165,$0828    ; Entrance 0: Start
	db $00 : dw $0503,$0205    ; Entrance 1: Checkpoint
	db $00 : dw $0653,$0805    ; Entrance 2: Return from BR1
	db $00 : dw $0948,$03D3    ; Entrance 3: Return from BR2
	db $00 : dw $09D6,$01A0    ; Entrance 4: Underwater Exit Door -> $1A
	db $FF
	dw $0264,$0365,$0000,$0000,$001A,$FFFF
	dw $FFFF

Pacifica_RipcurlBR1_Header:
	; BR1 Ripcurl Reef ($64): Collect 25 Stars ($2503), 40s, Room 1, Palette $2C
	dw $0002,$2503 : db $03 : dw $191F : db $01,$2C,$01 : dw $0000 : db $00 : dw $0000,$0000
	db $00 : dw $02BF,$029F    ; Entrance 0
	db $FF
	dw $FFFF

Pacifica_RipcurlBR2_Header:
	; BR2 Ripcurl Reef ($65): Find the Coin ($0101), 20s, Room 2, Palette $2C
	dw $0002,$0101 : db $03 : dw $191F : db $02,$2C,$01 : dw $0000 : db $00 : dw $0000,$0000
	db $00 : dw $0201,$029F    ; Entrance 0
	db $FF
	dw $FFFF

Pacifica_RipcurlLurchinPal:
	; GBA Ripcurl Reef Lurchin palette (warm golden-brown shell + bright lime-green inner body, white eyes)
	dw $1B3C,$1257,$1191,$08EB,$0466 ; 1..5:  golden-brown / olive-brown shell
	dw $23DF,$12DA,$09B1             ; 6..8:  golden-yellow spike tips
	dw $7FFF,$4632,$2D6C             ; 9..11: white eyes + neutral shadow
	dw $23F6,$138D,$0E86,$0962       ; 12..15: vivid lime-green inner body

Pacifica_SurfsUp_Arch:
	; Mode 8 frame loop ($0773=$15 -> CODE_B3C396/B7B00C) + DrainPipe water VRAM/HDMA/NMI ($0761=$0F B3DF41, $0763=$0F B3E130, $0771=$19 B39637)
	db $0F,$0F,$00,$01,$0C,$0C,$19,$15,$0E,$00,$00

Pacifica_SurfsUpMain_Header:
	; Main Surf's Up ($40): Mode 8 + Water Arch Pacifica_SurfsUp_Arch, Palette $28
	dw $0001 : db $07 : dw Pacifica_SurfsUp_Arch : db $00,$28,$00 : dw $0000,$000C : db $00 : dw $0040
	db $02 : dw $0234,$01AB    ; Entrance 0: Start
	db $00 : dw $1980,$01D0    ; Entrance 1: Checkpoint (above Toboggan $1980,$0219)
	db $40 : dw $1450,$01D4    ; Entrance 2: Return from BR1 (on Toboggan!)
	db $40 : dw $3697,$014C    ; Entrance 3: Return from BR2 (on foot)
	db $00 : dw $39C9,$01B1    ; Entrance 4: End Flagpole
	db $FF
	dw $0270,$0371,$FFFF       ; Bonus #1 -> $70 (ret Ent 2); Bonus #2 -> $71 (ret Ent 3)
	dw $FFFF

Pacifica_SurfsUpBR1_Header:
	; BR1 Surf's Up ($70): Collect 30 Stars ($3003), underwater Mode 7 with Layer 3 water Arch $1A3D, Palette $28
	dw $0002,$3003 : db $03 : dw $1A3D : db $00,$28,$00 : dw $0000,$000C : db $00 : dw $0000
	db $00 : dw $0133,$044C    ; Entrance 0
	db $FF
	dw $FFFF

Pacifica_SurfsUpBR2_Header:
	; BR2 Surf's Up ($71): Find the Coin ($0101), Toboggan Mode 8 Room 1 of SurfsUp pkg, Palette $28
	dw $0002,$0101 : db $03 : dw $1A27 : db $01,$28,$00 : dw $0000,$000C : db $00 : dw $0000
	db $00 : dw $011D,$01E7    ; Entrance 0
	db $FF
	dw $FFFF

Pacifica_DingyLargePipePal:
	; Dark metallic blue-steel recolor of Sprite_LargePipe ($0020) for Dingy Drain-Pipe ($3F/$94/$95)
	dw $6D88,$6147,$5906,$50C5,$48A4,$4063,$3843,$3022
	dw $2801,$2401,$1C00,$1800,$1000,$0C00,$0400

warnpc $FDFFFF

; ============================================================================
; 6a. DINGY DRAIN-PIPE, STORMY SEAS & SUNKEN SPRUCE TILEMAPS & BANANAS
; ============================================================================
org $B7FDCE
Pacifica_Dingy_TilemapDesc:
	; 88x124 compressed canvas ($0B00 x $0F80) containing Main + BR1 + BR2 (Mode 9 = 96x128 stride 96)
	dl Pacifica_Dingy_TilemapPkg&$7FFFFF
	dw $7800                   ; VRAM BG1 tilemap address (matches vanilla DrainPipe)
	dw $0B00,$0F80             ; Full compressed canvas: 88 x 124 tiles
	dw $0000,$0A80,$0000,$0BA0,$0009 ; Room 0: Main Dingy Drain-Pipe (84x93)
	dw $0000,$01A0,$0BC0,$0F80,$0009 ; Room 1: BR1 Dingy Drain-Pipe  (13x30)
	dw $0200,$0420,$0BC0,$0D80,$0009 ; Room 2: BR2 Dingy Drain-Pipe  (17x14)
	dw $FFFF

Pacifica_Stormy_TilemapDesc:
	; 374x16 compressed canvas ($2EC0 x $0200) containing Main + BR1 + BR2 (Mode 0 col-major h=16)
	dl Pacifica_Stormy_TilemapPkg&$7FFFFF
	dw $7800                   ; VRAM BG1 tilemap address (matches vanilla Pier)
	dw $2EC0,$0200             ; Full compressed canvas: 374 x 16 tiles
	dw $0000,$28A0,$0000,$0200,$0000 ; Room 0: Main Stormy Seas (325x16, Mode 0)
	dw $28A0,$2BA0,$0000,$0200,$0000 ; Room 1: BR1 Stormy Seas  (24x16, Mode 0)
	dw $2BA0,$2EC0,$0000,$0200,$0000 ; Room 2: BR2 Stormy Seas  (25x16, Mode 0)
	dw $FFFF

Pacifica_Sunken_TilemapDesc:
	; 58x78 compressed canvas ($0740 x $09C0) containing Main + BR1 + BR2 (Mode 7 = 80x256 stride 80)
	dl Pacifica_Sunken_TilemapPkg&$7FFFFF
	dw $6800                   ; VRAM BG1 tilemap address (matches vanilla Forest!)
	dw $0740,$09C0             ; Full compressed canvas: 58 x 78 tiles
	dw $0000,$0580,$0000,$09C0,$0007 ; Room 0: Main Sunken Spruce (44x78, Mode 7)
	dw $0580,$0740,$0000,$0200,$0007 ; Room 1: BR1 Sunken Spruce  (14x16, Mode 7)
	dw $0580,$0720,$0240,$0580,$0007 ; Room 2: BR2 Sunken Spruce  (13x26, Mode 7)
	dw $FFFF
Pacifica_Cliff_TilemapDesc:
	; 28x273 compressed canvas ($0380 x $2220) containing Main + BR1 + BR2 (Mode 4 = stride 32)
	dl Pacifica_Cliff_TilemapPkg&$7FFFFF
	dw $7800                   ; VRAM BG1 tilemap address (matches vanilla Mountain!)
	dw $0380,$2220             ; Full compressed canvas: 28 x 273 tiles
	dw $0000,$0300,$0000,$1F00,$0004 ; Room 0: Main Cliffside Blast (24x248, Mode 4)
	dw $0000,$0180,$1F00,$2140,$0004 ; Room 1: BR1 Cliffside Blast  (12x18,  Mode 4)
	dw $0000,$0380,$2140,$2220,$0004 ; Room 2: BR2 Cliffside Blast  (28x7,   Mode 4)
	dw $FFFF

Pacifica_Ripcurl_TilemapDesc:
	; 72x84 compressed canvas ($0900 x $0A80) containing Main + BR1 + BR2 (Mode 7 = stride 80)
	dl Pacifica_Ripcurl_TilemapPkg&$7FFFFF
	dw $7800                   ; VRAM BG1 tilemap address (matches vanilla Coral Reef!)
	dw $0900,$0A80             ; Full compressed canvas: 72 x 84 tiles
	dw $0000,$0900,$0000,$07A0,$0007 ; Room 0: Main Ripcurl Reef (72x61, Mode 7)
	dw $0000,$0200,$07A0,$0A80,$0007 ; Room 1: BR1 Ripcurl Reef  (16x23, Mode 7)
	dw $0200,$0520,$07A0,$0980,$0007 ; Room 2: BR2 Ripcurl Reef  (25x15, Mode 7)
	dw $FFFF

Pacifica_SurfsUp_TilemapDesc:
	; 514x16 compressed canvas ($4040 x $0200) containing Main (458x16) + BR2 (56x16) (Mode 8 col-major)
	dl Pacifica_SurfsUp_TilemapPkg&$7FFFFF
	dw $7800                   ; VRAM BG1 tilemap address (matches vanilla DrainPipe!)
	dw $4040,$0200             ; Full compressed canvas: 514 x 16 tiles
	dw $0000,$3940,$0000,$0200,$0008 ; Room 0: Main Surf's Up (458x16, Mode 8)
	dw $3940,$4040,$0000,$0200,$0008 ; Room 1: BR2 Surf's Up  (56x16,  Mode 8)
	dw $FFFF

Pacifica_SurfsUpBR1_TilemapDesc:
	; 19x32 compressed canvas ($0260 x $0400) for underwater BR1 (Mode 7 stride 80)
	dl Pacifica_SurfsUpBR1_TilemapPkg&$7FFFFF
	dw $7800
	dw $0260,$0400
	dw $0000,$0260,$0000,$0400,$0007 ; Room 0: BR1 Surf's Up (19x32, Mode 7)
	dw $FFFF
warnpc $B7FFFF

org $FC6240
Pacifica_Dingy_TilemapPkg:
	; 100% REUSES vanilla DrainPipe Map32, Collision table, and 4bpp GFX (ZERO new graphic assets!)
	dl $E74312&$7FFFFF         ; Vanilla DATA_E74312 (Map32/Layer2_Level_DrainPipe.bin)
	dl $E756EA                 ; Vanilla DATA_E756EA (DrainPipe 32x32 collision properties)
	dl $E7588E&$7FFFFF         ; Vanilla DATA_E7588E (GFX_Layer1_DrainPipeLevels.bin)
	incbin "../assets/dingy_drainpipe/DingyDrainPipe_Tilemap.bin"

Pacifica_Stormy_TilemapPkg:
	; 100% REUSES vanilla Pier Map32, Collision table, and 4bpp GFX (ZERO new graphic assets!)
	dl $E53A78&$7FFFFF         ; Vanilla Layer2_Level_Pier.bin
	dl $E54A01                 ; Vanilla Pier 32x32 collision properties
	dl $E54C41&$7FFFFF         ; Vanilla GFX_Layer2_PierLevels.bin
	incbin "../assets/stormy_seas/StormySeas_Tilemap.bin"
incsrc "../assets/dingy_drainpipe/Dingy_WaterWin.inc"
warnpc $FC7DD3

org $F98000
Pacifica_Sunken_TilemapPkg:
	; 100% REUSES vanilla Forest Map32, Collision table, and 4bpp GFX (ZERO new graphic assets!)
	dl $E67BF9&$7FFFFF         ; Vanilla Layer2_Level_Forest.bin
	dl $E699BF                 ; Vanilla Forest 32x32 collision properties
	dl $E69DCF&$7FFFFF         ; Vanilla GFX_Layer1_ForestLevels.bin
	incbin "../assets/sunken_spruce/SunkenSpruce_Tilemap.bin"
warnpc $F98FB2

org $F1EC35
Pacifica_Cliff_TilemapPkg:
	; 100% REUSES vanilla Mountain Map32, Collision table, and 4bpp GFX (ZERO new graphic assets!)
	dl $E1EB1B&$7FFFFF         ; Vanilla Layer2_Level_Mountain.bin
	dl $E213F8                 ; Vanilla Mountain 32x32 collision properties
	dl $E21914&$7FFFFF         ; Vanilla GFX_Layer1_MountainLevels.bin
	incbin "../assets/cliffside_blast/CliffsideBlast_Tilemap.bin"
warnpc $F20000

org $C0CB99
Pacifica_WaterfallAnim:
	; 8 seamless frames * 35 tiles * 32 bytes = 8,960 B ($2300 -> $C0CB99..$C0EE98)
	incbin "../assets/Pacifica_WaterfallAnim.bin"

Pacifica_Ripcurl_TilemapPkg:
	; 100% REUSES vanilla Coral Reef Map32, Collision table, and 4bpp GFX (ZERO new graphic assets!)
	dl $E12377&$7FFFFF         ; Vanilla Layer1_Level_CoralReef.bin (Map32)
	dl $E14D38                 ; Vanilla Coral Reef collision properties
	dl $E15058&$7FFFFF         ; Vanilla GFX_Layer2_CoralReefLevels.bin
	incbin "../assets/ripcurl_reef/RipcurlReef_Tilemap.bin"
warnpc $C0FFB0

org $FCE93E
Pacifica_SurfsUp_TilemapPkg:
	; 100% REUSES vanilla DrainPipe Map32, Collision table, and 4bpp GFX
	dl $E74312&$7FFFFF
	dl $E756EA
	dl $E7588E&$7FFFFF
	incbin "../assets/surfs_up/SurfsUpMainBR2_Tilemap.bin"

Pacifica_SurfsUpBR1_TilemapPkg:
	dl $E74312&$7FFFFF
	dl $E756EA
	dl $E7588E&$7FFFFF
	incbin "../assets/surfs_up/SurfsUpBR1_Tilemap.bin"
warnpc $FCF7FF

org $ECF780
Pacifica_DingyMain_Bananas:
	incbin "../assets/dingy_drainpipe/DingyMain_Bananas.bin"
Pacifica_DingyMain_Bananas_End:
Pacifica_DingyBR1_Bananas:
	incbin "../assets/dingy_drainpipe/DingyBR1_Bananas.bin"
Pacifica_DingyBR1_Bananas_End:
Pacifica_DingyBR2_Bananas:
	incbin "../assets/dingy_drainpipe/DingyBR2_Bananas.bin"
Pacifica_DingyBR2_Bananas_End:
Pacifica_StormyMain_Bananas:
	incbin "../assets/stormy_seas/StormyMain_Bananas.bin"
Pacifica_StormyMain_Bananas_End:
Pacifica_SunkenMain_Bananas:
	incbin "../assets/sunken_spruce/SunkenMain_Bananas.bin"
Pacifica_SunkenMain_Bananas_End:
Pacifica_SunkenBR1_Bananas:
	incbin "../assets/sunken_spruce/SunkenBR1_Bananas.bin"
Pacifica_SunkenBR1_Bananas_End:
Pacifica_SunkenBR2_Bananas:
	incbin "../assets/sunken_spruce/SunkenBR2_Bananas.bin"
Pacifica_SunkenBR2_Bananas_End:
Pacifica_CliffMain_Bananas:
	incbin "../assets/cliffside_blast/CliffsideMain_Bananas.bin"
Pacifica_CliffMain_Bananas_End:
Pacifica_CliffBR1_Bananas:
	incbin "../assets/cliffside_blast/CliffsideBR1_Bananas.bin"
Pacifica_CliffBR1_Bananas_End:
Pacifica_RipcurlMain_Bananas:
	incbin "../assets/ripcurl_reef/RipcurlMain_Bananas.bin"
Pacifica_RipcurlMain_Bananas_End:
Pacifica_RipcurlBR1_Bananas:
	incbin "../assets/ripcurl_reef/RipcurlBR1_Bananas.bin"
Pacifica_RipcurlBR1_Bananas_End:
Pacifica_RipcurlBR2_Bananas:
	incbin "../assets/ripcurl_reef/RipcurlBR2_Bananas.bin"
Pacifica_RipcurlBR2_Bananas_End:
Pacifica_SurfsUpMain_Bananas:
	incbin "../assets/surfs_up/SurfsUpMain_Bananas.bin"
Pacifica_SurfsUpMain_Bananas_End:
Pacifica_SurfsUpBR1_Bananas:
	incbin "../assets/surfs_up/SurfsUpBR1_Bananas.bin"
Pacifica_SurfsUpBR1_Bananas_End:
warnpc $ECFFFF

; ============================================================================
; 6b. BANK $EC & $FF LOSSLESS BG2 WATER GFX (Verified GarbageData blocks!)
; ============================================================================
org $ECB2A0
Pacifica_BG2_GFX_Part1:
	; 220 lossless image.png water tiles = 7,040 B ($1B80) inside $ECB29D..$ECCFFF
	incbin "../assets/Pacifica_BG2_GFX_Part1.bin"
warnpc $ECCFFF

org $FFBE30
Pacifica_BG2_GFX_Part2:
	; 196 lossless image.png water tiles = 6,272 B ($1880) inside $FFBE22..$FFDB7F
	incbin "../assets/Pacifica_BG2_GFX_Part2.bin"
warnpc $FFDB7F

; ============================================================================
; 7. BANK $FA GFX & TILEMAP (Contiguous GarbageData $FAA1B6..$FAFFFB = 24,134 B)
; ============================================================================
org $FAA1C0

Pacifica_GFX:
	incbin "../assets/Pacifica_GFX.bin"

Pacifica_Tilemap:
	incbin "../assets/Pacifica_Tilemap.bin"

warnpc $FAFFFB

; ============================================================================
; 8. BANK $FE COLLISION, NAMES & CODE (Contiguous GarbageData $FEE9F5..$FEFFFF)
; ============================================================================
org $FEEA00

Pacifica_Collision:
	incbin "../assets/Pacifica_Collision.bin"

; Official Pacifica Area Name strings (null-terminated uppercase ASCII)
Pacifica_NamePtrTable:
	dw Str_Pacifica
	dw Str_DingyDrainPipe
	dw Str_StormySeas
	dw Str_SunkenSpruce
	dw Str_CliffsideBlast
	dw Str_RipcurlReef
	dw Str_SurfsUp
	dw Str_BarbossBarrier

Str_Pacifica:        db "PACIFICA",$00
Str_DingyDrainPipe:  db "DINGY DRAIN-PIPE",$00
Str_StormySeas:      db "STORMY SEAS",$00
Str_SunkenSpruce:    db "SUNKEN SPRUCE",$00
Str_CliffsideBlast:  db "CLIFFSIDE BLAST",$00
Str_RipcurlReef:     db "RIPCURL REEF",$00
Str_SurfsUp:         db "SURF'S UP",$00
Str_BarbossBarrier:  db "BARBOS'S BARRIER",$00

; 8-frame source address table inside Bank $FE (each frame = $0460 bytes = 35 tiles)
Pacifica_WaterfallFramePtrs:
	dw Pacifica_WaterfallAnim+$0000
	dw Pacifica_WaterfallAnim+$0460
	dw Pacifica_WaterfallAnim+$08C0
	dw Pacifica_WaterfallAnim+$0D20
	dw Pacifica_WaterfallAnim+$1180
	dw Pacifica_WaterfallAnim+$15E0
	dw Pacifica_WaterfallAnim+$1A40
	dw Pacifica_WaterfallAnim+$1EA0

; --- Helper Routines ---

; Map one of Pacifica's 7 cloned Level IDs (in A) -> $0632 offset for $1CE1..$1CE7
Pacifica_MapLevelToSlot:
	CMP.w #$003F : BNE.b + : LDA.w #(!PAC_SLOT_BASE+1) : RTS : + ; Dingy Drain-Pipe ($1CE1)
	CMP.w #$0026 : BNE.b + : LDA.w #(!PAC_SLOT_BASE+2) : RTS : + ; Stormy Seas      ($1CE2)
	CMP.w #$0031 : BNE.b + : LDA.w #(!PAC_SLOT_BASE+3) : RTS : + ; Sunken Spruce    ($1CE3)
	CMP.w #$004A : BNE.b + : LDA.w #(!PAC_SLOT_BASE+4) : RTS : + ; Cliffside Blast  ($1CE4)
	CMP.w #$0035 : BNE.b + : LDA.w #(!PAC_SLOT_BASE+5) : RTS : + ; Ripcurl Reef     ($1CE5)
	CMP.w #$0040 : BNE.b + : LDA.w #(!PAC_SLOT_BASE+6) : RTS : + ; Surf's Up        ($1CE6)
	CMP.w #$0022 : BNE.b + : LDA.w #(!PAC_SLOT_BASE+7) : RTS : + ; Barbos's Barrier ($1CE7)
	RTS

; Map Pacifica's 6 main levels -> Koin 2-bit index 0..5 (C=0), else C=1
Pacifica_MapKoinIdx:
	CMP.w #$003F : BNE.b + : LDA.w #$0000 : CLC : RTS : +
	CMP.w #$0026 : BNE.b + : LDA.w #$0001 : CLC : RTS : +
	CMP.w #$0031 : BNE.b + : LDA.w #$0002 : CLC : RTS : +
	CMP.w #$004A : BNE.b + : LDA.w #$0003 : CLC : RTS : +
	CMP.w #$0035 : BNE.b + : LDA.w #$0004 : CLC : RTS : +
	CMP.w #$0040 : BNE.b + : LDA.w #$0005 : CLC : RTS : +
	SEC
	RTS

Pacifica_ReadProgressY:
	; Remap World 9 Main Map flag ($0065 = $09+$5C) -> $1CE0 on ALL worlds (incl. Main Map!)
	CMP.w #$0065
	BNE.b .not_world9_flag
	LDA.w #(!PAC_SLOT_BASE+0)
	TAY
	LDA.w $0632,y
	RTL
.not_world9_flag:
	PHA
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	PLA
	CMP.w #$005E               ; Swanky's Sideshow in World 9 ($02 + $09 + $53)
	BNE.b .not_swanky
	LDA.w #(!PAC_SLOT_BASE+8)  ; -> $1CE8
	BRA.b .do_load
.not_swanky:
	CMP.w #$0056               ; Wrinkly's Save Cave in World 9 ($00 + $09 + $4D)
	BNE.b .not_wrinkly
	LDA.w #(!PAC_SLOT_BASE+9)  ; -> $1CE9
	BRA.b .do_load
.not_wrinkly:
	JSR.w Pacifica_MapLevelToSlot
.do_load:
	TAY
	LDA.w $0632,y
	RTL
.vanilla:
	PLA
	TAY
	LDA.w $0632,y
	RTL

Pacifica_GetLevelProgressX_Load:
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.w $05B9
	JSR.w Pacifica_MapLevelToSlot
	TAX
	LDA.w $0632,x
	RTL
.vanilla:
	LDX.w $05B9
	LDA.w $0632,x
	RTL

Pacifica_GetLevelProgressX_Ora:
	PHA
	LDA.w $05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.w $05B9
	AND.w #$00FF
	JSR.w Pacifica_MapLevelToSlot
	TAX
	PLA
	ORA.w $0632,x
	RTL
.vanilla:
	LDX.w $05B9
	PLA
	ORA.w $0632,x
	RTL

; Koin 2-bit state reader (preserves X, returns A=0..2 with matching Z flag)
Pacifica_KoinRead:
	PHX
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.w $05B9
	JSR.w Pacifica_MapKoinIdx
	BCS.b .vanilla
	PHA
	LSR
	LSR
	TAY
	LDA.w !PAC_KOIN,y
	STA.b $1A
	PLA
	AND.w #$0003
	BRA.b .shift
.vanilla:
	LDA.w $05B9
	SEC
	SBC.w #$0025
	LSR
	LSR
	TAY
	LDA.w $0697,y
	STA.b $1A
	LDA.w $05B9
	SEC
	SBC.w #$0025
	AND.w #$0003
.shift:
	BEQ.b .done
.loop:
	LSR.b $1A
	LSR.b $1A
	DEC
	BNE.b .loop
.done:
	PLX
	LDA.b $1A
	AND.w #$0003
	CMP.w #$0003               ; Clamp out-of-range state 3 -> 0 (DATA_B6A06D only has 0..2!)
	BNE.b .ret
	LDA.w #$0000
.ret:
	AND.w #$0003               ; Ensure Z flag matches A for caller's BNE/BEQ
	RTL

; Koin 2-bit state writer (A=0..2, preserves X)
Pacifica_KoinWrite:
	PHX
	STA.b $1A
	LDA.w #$FFFC
	STA.b $1C
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.w $05B9
	JSR.w Pacifica_MapKoinIdx
	BCS.b .vanilla
	PHA
	LSR
	LSR
	TAY
	PLA
	AND.w #$0003
	BEQ.b .store_pac
.loop_pac:
	ASL.b $1A
	ASL.b $1A
	SEC
	ROL.b $1C
	ROL.b $1C
	DEC
	BNE.b .loop_pac
.store_pac:
	LDA.w !PAC_KOIN,y
	AND.b $1C
	ORA.b $1A
	STA.w !PAC_KOIN,y
	PLX
	RTL
.vanilla:
	LDA.w $05B9
	SEC
	SBC.w #$0025
	LSR
	LSR
	TAY
	LDA.w $05B9
	SEC
	SBC.w #$0025
	AND.w #$0003
	BEQ.b .store_van
.loop_van:
	ASL.b $1A
	ASL.b $1A
	SEC
	ROL.b $1C
	ROL.b $1C
	DEC
	BNE.b .loop_van
.store_van:
	LDA.w $0697,y
	AND.b $1C
	ORA.b $1A
	STA.w $0697,y
	PLX
	RTL

; SRAM Save hook (entered from $8092CF in 8-bit A, 16-bit X/Y)
Pacifica_SaveSRAM:
	LDA.w $05B5
	LDY.w #$00DD
	STA.b [$D0],y
	; Persist 16-byte Pacifica progress/Koin block ($06B0..$06BF -> [$D0]+$E0..$EF)
	LDX.w #$000F
	LDY.w #$00EF
.save_pac:
	LDA.w !PAC_RAM,x
	STA.b [$D0],y
	DEY
	DEX
	BPL.b .save_pac
	REP.b #$20
	RTL

; SRAM Load hook (entered from $80938E in 8-bit A, 16-bit X/Y)
Pacifica_LoadSRAM:
	LDY.w #$00DD
	LDA.b [$D0],y
	STA.w $05B5
	; Restore 16-byte Pacifica progress/Koin block ([$D0]+$E0..$EF -> $06B0..$06BF)
	LDX.w #$000F
	LDY.w #$00EF
.load_pac:
	LDA.b [$D0],y
	STA.w !PAC_RAM,x
	DEY
	DEX
	BPL.b .load_pac
	REP.b #$20
	JSR.w Pacifica_SetTwoBonusBits
if !PACIFICA_QUICK_TEST
	JSR.w Pacifica_UnlockAllTest
endif
	; Guard: if saved inside World 9 ($05E5 == 9) while Pacifica's Wrinkly ($06B9 bit 0)
	; is not unlocked (e.g. legacy save or reset progress), spawn safely at Main Map Wrinkly!
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .done
	LDA.w !PAC_WRINKLY
	BIT.w #$0001
	BNE.b .done
	STZ.w $05E5                ; World 0 = Main Map (Northern Kremisphere)
	LDA.w #$0001
	STA.w $05E7                ; Node 1 = Main Map Wrinkly's Save Cave
	STZ.w $05E3
	STZ.w $05ED
	STZ.w $05EF
.done:
	RTL

; Mark bit $10 ("3rd bonus N/A") on Pacifica's 6 two-bonus levels ($06B1..$06B6) so 2/2 bonuses raise the full flagpole!
Pacifica_SetTwoBonusBits:
	PHP
	REP.b #$20
	LDA.l $7E0000+!PAC_LVL1_DINGY
	ORA.w #$1010
	STA.l $7E0000+!PAC_LVL1_DINGY
	LDA.l $7E0000+!PAC_LVL3_SUNKEN
	ORA.w #$1010
	STA.l $7E0000+!PAC_LVL3_SUNKEN
	LDA.l $7E0000+!PAC_LVL5_RIPCURL
	ORA.w #$1010
	STA.l $7E0000+!PAC_LVL5_RIPCURL
	PLP
	RTS

Pacifica_UnlockAllTest:
	PHB
	PEA.w $0000
	PLB
	PLB
	LDA.w #$0001
	TSB.w !PAC_WORLD_FLAG
	TSB.w $0639                ; Barnacle's Cabin
	TSB.w !PAC_BOSS_BARBOS     ; Barbos's Barrier
	LDA.w #$0003
	TSB.w !PAC_LVL1_DINGY
	TSB.w !PAC_LVL2_STORMY
	TSB.w !PAC_LVL3_SUNKEN
	TSB.w !PAC_LVL4_CLIFFSIDE
	TSB.w !PAC_LVL5_RIPCURL
	TSB.w !PAC_LVL6_SURFSUP
	LDA.w #$0081
	TSB.w !PAC_SWANKY
	TSB.w !PAC_WRINKLY
	PLB
	RTS

Pacifica_GetWorldDesc:
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .pacifica
	ASL
	TAY
	LDX.w !ADDR_DATA_B4CFB9,y
	RTL
.pacifica:
	LDX.w #Pacifica_WorldDesc
	RTL

Pacifica_Dispatch_Init:
	LDA.w $05E5
	BNE.b .not_main
	; Ensure Pacifica (World 9) is unlocked on Main Map even when loading an existing .sav
	LDA.w #$0001
	TSB.w !PAC_WORLD_FLAG
if !PACIFICA_QUICK_TEST
	JSR.w Pacifica_UnlockAllTest
endif
	LDA.w $05E5
.not_main:
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b Pacifica_Submap_Init
	ASL
	TAX
	JML.l $B4BBE2

Pacifica_Submap_Init:
	; 1. Copy 32x28 (896 bytes) swimming collision map into $7E82E8
	LDX.w #$0000
.copy_coll:
	LDA.l Pacifica_Collision,x
	STA.l $7E82E8,x
	INX
	INX
	CPX.w #$0380
	BNE.b .copy_coll

	; 2. Show BG1 (land+waterfall) + BG2 (silky HDMA lake water) + OBJ on Main Screen
	SEP.b #$20
	LDA.b #$13
	STA.l !REG_TM
	LDA.b #$00
	STA.l !REG_TS
	STA.l $00210D              ; BG1HOFS = 0
	STA.l $00210D
	STA.l $00210E              ; BG1VOFS = 0
	STA.l $00210E
	STA.l $002110              ; BG2VOFS = 0
	STA.l $002110
	REP.b #$20

	; 3. Sequential level unlocking (only Dingy Drain-Pipe starts unlocked; each check independent!)
	JSR.w Pacifica_SetTwoBonusBits
	LDA.w #$0001
	TSB.w !PAC_LVL1_DINGY      ; Level 1: Dingy Drain-Pipe always available on entry
if !PACIFICA_QUICK_TEST
	JSR.w Pacifica_UnlockAllTest
endif

	LDA.w !PAC_LVL1_DINGY
	BIT.w #$0002               ; Beat Dingy Drain-Pipe?
	BEQ.b .chk2
	LDA.w #$0001
	TSB.w $0639                ; Barnacle's Cabin
	TSB.w !PAC_LVL2_STORMY     ; Level 2: Stormy Seas
.chk2:
	LDA.w !PAC_LVL2_STORMY
	BIT.w #$0002               ; Beat Stormy Seas?
	BEQ.b .chk3
	LDA.w #$0081
	TSB.w !PAC_SWANKY          ; Swanky's Sideshow (World 9 -> $1FE8, hut bit $80 + unlocked $01)
	LDA.w #$0001
	TSB.w !PAC_LVL3_SUNKEN     ; Level 3: Sunken Spruce
.chk3:
	LDA.w !PAC_LVL3_SUNKEN
	BIT.w #$0002               ; Beat Sunken Spruce?
	BEQ.b .chk4
	LDA.w #$0001
	TSB.w !PAC_LVL4_CLIFFSIDE  ; Level 4: Cliffside Blast
.chk4:
	LDA.w !PAC_LVL4_CLIFFSIDE
	BIT.w #$0002               ; Beat Cliffside Blast? (opens bottom lake!)
	BEQ.b .chk5
	LDA.w #$0081
	TSB.w !PAC_WRINKLY         ; Wrinkly's Save Cave (World 9 -> $1FE9, hut bit $80 + unlocked $01)
	LDA.w #$0001
	TSB.w !PAC_LVL5_RIPCURL    ; Level 5: Ripcurl Reef
.chk5:
	LDA.w !PAC_LVL5_RIPCURL
	BIT.w #$0002               ; Beat Ripcurl Reef?
	BEQ.b .chk6
	LDA.w #$0001
	TSB.w !PAC_LVL6_SURFSUP    ; Level 6: Surf's Up
.chk6:
	LDA.w !PAC_LVL6_SURFSUP
	BIT.w #$0002               ; Beat Surf's Up?
	BEQ.b .chk7
	LDA.w #$0001
	TSB.w !PAC_BOSS_BARBOS     ; Boss: Barbos's Barrier
.chk7:
	LDA.w !PAC_BOSS_BARBOS
	BIT.w #$0002               ; Beat Barbos?
	BEQ.b .chk_done
	LDA.w #$0002
	TSB.w !PAC_WORLD_FLAG      ; Mark Pacifica world cleared on Main Map!
.chk_done:

	; 4. Save NW Lake boat return coordinates (parked right below Pacifica's wooden ladder!)
	LDA.w #$0164
	STA.w $05ED
	LDA.w #$01E8
	STA.w $05EF

	; 5. Zero player X collision offset ($52,x = 0 like Cotton-Top Cove)
	LDX.w $04F9
	STZ.b $52,x

	; 5b. Spawn official DKC3 flickering golden cave light inside Wrinkly's Save Cave ($0E, $90, X-flipped to shine right!)
	LDY.w #$0210
	JSL.l !ADDR_CODE_BB8585
	LDX.b $76
	LDA.w #$000E
	STA.b $12,x
	LDA.w #$0090
	STA.b $16,x
	LDA.b $1E,x
	ORA.w #$4000               ; H-flip (exact same flag Rare uses in vanilla Bank $B4 for right-facing caves!)
	STA.b $1E,x

	; 6. Set up DKC3's official sinusoidal BG2HOFS water distortion HDMA (identical to Lake Orangatanga!)
	;    Builds 29 indirect HDMA entries ($88, $A1BA) at $7EA15A..$7EA1B0 + $00 terminator at $7EA1B1
	LDX.w #$0000
.hdma_tbl:
	LDA.w #$0088
	STA.l $7EA15A,x
	LDA.w #$A1BA
	STA.l $7EA15B,x
	INX
	INX
	INX
	CPX.w #$0057
	BNE.b .hdma_tbl
	LDA.w #$0000
	STA.l $7EA15A,x            ; HDMA table terminator ($00 at $7EA1B1)
	; 8-scanline sinusoidal ripple offsets at $7EA1BA..$7EA1C9: 0, 0, +1, +1, +2, +2, +1, +1
	STA.l $7EA1BA
	STA.l $7EA1BC
	LDA.w #$0001
	STA.l $7EA1BE
	STA.l $7EA1C0
	STA.l $7EA1C6
	STA.l $7EA1C8
	INC
	STA.l $7EA1C2
	STA.l $7EA1C4
	; Program HDMA Channel 1 -> $210F (BG2HOFS), mode $42 (indirect 2x1 write)
	LDA.w #$0F42
	STA.l $004310
	LDA.w #$A15A
	STA.l $004312
	SEP.b #$20
	LDA.b #$7E
	STA.l $004314
	STA.l $004317
	REP.b #$20
	LDA.w #$0201               ; Enable HDMA Channel 1 ($420C = $02, same as Lake Orangatanga!)
	STA.w $04E4
	STZ.w $1C67

	; 7. Auto-walk LEFT (dir offset 9!) from Node 0 -> Node 1 if entering fresh
	LDX.w #$0009
	JML.l !ADDR_CODE_B4BCCD

Pacifica_Dispatch_NMI:
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .pacifica
	ASL
	TAX
	JML.l $B4BBFC
.pacifica:
	; 1. Animate Pacifica's 5x7 waterfall + churning base foam every 4 VBlanks (Bank $FE -> VRAM $4850)
	LDA.b $00
	BIT.w #$0003
	BNE.b .water_anim
	LSR
	AND.w #$000E               ; 0, 2, 4, 6, 8, 10, 12, 14
	TAX
	LDA.l Pacifica_WaterfallFramePtrs,x
	STA.l !REG_DMA0_SRCL
	LDA.w #$0460               ; 35 tiles * 32 bytes = 1,120 bytes
	STA.l !REG_DMA0_SIZEL
	LDA.w #$4850               ; VRAM word address of tile 645 ($2000 + 645*16)
	STA.l !REG_VMADDL
	LDA.w #$1801               ; DMA mode 1 (2 regs write once) -> $2118/$2119 (VMDATAL/H)
	STA.l !REG_DMA0_PARAMS
	SEP.b #$20
	LDA.b #(Pacifica_WaterfallAnim>>16)
	STA.l !REG_DMA0_SRCB
	LDA.b #$80
	STA.l !REG_VMAIN
	LDA.b #$01
	STA.l !REG_MDMAEN
	REP.b #$20

.water_anim:
	; 2. Official DKC3 sinusoidal BG2 water distortion (identical to Lake Orangatanga CODE_B4C8E5!)
	;    Shifts the 8-scanline BG2HOFS sine wave down smoothly by 1 scanline every 4 VBlanks!
	SEP.b #$20
	LDA.b $00
	LSR
	LSR
	AND.b #$07
	CLC
	ADC.b #$81
	STA.l $7EA15A
	REP.b #$20
	JML.l $B4CC56              ; RTS in Bank $B4

Pacifica_Dispatch_Frame:
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .pacifica
	ASL
	TAX
	JML.l $B4BC16
.pacifica:
	JML.l $B4CC56              ; RTS in Bank $B4

Pacifica_GetFlagCoordPtr:
	CPY.w #(!PACIFICA_WORLD_ID*2)
	BEQ.b .world9
	CPY.w #$0000
	BNE.b .vanilla
	LDA.b $26
	CMP.w #$0024
	BNE.b .vanilla
	LDA.w #Pacifica_MainMapFlagCoord
	RTL
.world9:
	LDA.w #Pacifica_FlagCoords
	CLC
	ADC.b $26
	RTL
.vanilla:
	LDA.w !ADDR_DATA_B4CEDB,y
	CLC
	ADC.b $26
	RTL

Pacifica_WaterFlagCheck:
	; Node 22 (Pacifica) is now a LAND node on the south coast of the giant northern lake
	; (no longer a NW Lake water flag), so restore vanilla behavior cleanly!
	LDA.w $05E7
	BNE.b .skip
	JML.l $B2E707
.skip:
	JML.l $B2E73F

Pacifica_GetDockBoxes:
	LDA.w $05E5
	BEQ.b .main_map
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .world9
	ASL
	TAX
	LDA.l !ADDR_DATA_B2C7BC,x
	TAX
	RTL
.main_map:
	LDX.w #(MainMap_DockBoxes-!ADDR_DATA_B2C7BC)
	RTL
.world9:
	LDX.w #(Pacifica_DockBoxes-!ADDR_DATA_B2C7BC)
	RTL

Pacifica_GetUploadList:
	CMP.w #!PACIFICA_CUSTOM_ID
	BEQ.b .pacifica
	ASL
	TAY
	LDX.w !ADDR_DATA_FD1B03,y
	RTL
.pacifica:
	LDX.w #(Pacifica_UploadList-!ADDR_DATA_FD1B03)
	RTL

Pacifica_GetPalettePtr:
	CMP.w #!PACIFICA_CUSTOM_ID
	BEQ.b .pacifica
	PHA
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla_pop
	PLA
	CMP.w #$003D : BNE.b + : LDA.w #DingyDrainPipe_Palette : RTL : + ; Level 1: Dingy Drain-Pipe
	CMP.w #$0062 : BNE.b + : LDA.w #StormySeas_Palette     : RTL : + ; Level 2: Stormy Seas ($62)
	CMP.w #$0068 : BNE.b + : LDA.w #SunkenSpruce_Palette   : RTL : + ; Level 3: Sunken Spruce
	CMP.w #$006C : BNE.b + : LDA.w #CliffsideBlast_Palette : RTL : + ; Level 4: Cliffside Blast
	CMP.w #$002C : BNE.b + : LDA.w #RipcurlReef_Palette    : RTL : + ; Level 5: Ripcurl Reef
	CMP.w #$0028 : BNE.b + : LDA.w #SurfsUp_Palette        : RTL : + ; Level 6: Surf's Up
	BRA.b .vanilla
.vanilla_pop:
	PLA
.vanilla:
	ASL
	TAX
	LDA.l !ADDR_DATA_FD54E9,x
	RTL
.pacifica:
	LDA.w #Pacifica_Palette
	RTL

Pacifica_CopyAreaName:
	; Entered from $B4B8D1 with DBR=$7E, $B4 pushed on stack, A = AreaNameID - 1
	CMP.w #(!NAME_PACIFICA-1)
	BCC.b .vanilla
	CMP.w #!NAME_BARBOSS_BARRIER
	BCS.b .vanilla
	SEC
	SBC.w #(!NAME_PACIFICA-1)
	ASL
	TAX
	LDA.l Pacifica_NamePtrTable,x
	TAX
	LDY.w #$0000
	SEP.b #$20
.copy:
	LDA.l $FE0000,x
	BEQ.b .done
	STA.w $FFE0,y
	INX
	INY
	BRA.b .copy
.done:
	REP.b #$20
	TYX
	JML.l $B4B8EB
.vanilla:
	ASL
	TAX
	LDA.l $7EA7BA,x
	JML.l $B4B8D7

Pacifica_NewGameInit:
	; Vanilla tail of CODE_B4BC2B
	LDA.w #$0084
	TSB.w $0649
	; Clear Pacifica's 16-byte progress/Koin block ($1CE0..$1CEF)
	PHX
	LDX.w #$000E
.clr:
	STZ.w !PAC_RAM,x
	DEX
	DEX
	BPL.b .clr
	PLX
	; Unlock World 9 (Pacifica) on the Main Map ($1FE0)
	LDA.w #$0001
	TSB.w !PAC_WORLD_FLAG
	JSR.w Pacifica_SetTwoBonusBits
if !PACIFICA_QUICK_TEST
	JSR.w Pacifica_UnlockAllTest
endif
	RTL

; Hook 2r ($808A7D): Disable Poisonous Pipeline's reversed Left/Right controls in World 9 Dingy Drain-Pipe
; Returns Z=1 (skip swap) when $05AF bit 9 was 0 OR when playing Dingy Drain-Pipe ($3F) in World 9.
Pacifica_CheckRevControls:
	LDA.w #$0200
	TRB.w $05AF
	BEQ.b .skip
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .do_swap
	LDA.w $05B9
	CMP.w #$003F
	BEQ.b .skip
	LDA.b $C0
	AND.w #$00FF
	CMP.w #$0094
	BEQ.b .skip
.do_swap:
	LDA.w #$0001               ; Z=0 -> keep vanilla reversed controls (e.g. World 7 Poisonous Pipeline)
	RTL
.skip:
	LDA.w #$0000               ; Z=1 -> BEQ $808AB5 skips Left/Right inversion
	RTL

; Hook 2t ($BB99FA): Stormy Seas ($26) night sprite tint + Dingy ($3F/$94) BG3 foam full-width VRAM tiling
Pacifica_LevelSpriteTint:
	LDA.w $05E5
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .done
	LDA.w $05B9
	CMP.w #$0026               ; Stormy Seas
	BNE.b .chk_dingy
	LDA.w #$A000               ; Bit 15 = read sprites from $7E3180 (CODE_BB9644); Bit 13 = night dimmer (CODE_BBBD77)
	TSB.w $0775
	BRA.b .done
.chk_dingy:
	LDA.b $C0
	AND.w #$00FF
	CMP.w #$003F               ; Dingy Drain-Pipe Main
	BEQ.b .do_foam
	CMP.w #$0094               ; Dingy Drain-Pipe BR1
	BNE.b .done
.do_foam:
	JSR.w Pacifica_TileDingyBG3Foam
.done:
	JML.l $BBBC73

; Hook 2u ($B4B862, $B4B92D, $B4BA47): Resolve Main Map Path $1F (Dock -> Pacifica) & $20 (Pacifica -> Boat)
Pacifica_ResolvePathEntry:
	ADC.b $1A                  ; A = (pathID - 1) * 6
	PHA
	LDA.w $05E5
	BNE.b .vanilla
	PLA
	CMP.w #$00B4               ; Path $1F (31 -> 30*6 = $B4)
	BNE.b .chk20
	LDA.w #MainMap_Path1F
	CLC                        ; Guarantee C=0 for CODE_B4B922's following ADC.b $1C!
	RTL
.chk20:
	CMP.w #$00BA               ; Path $20 (32 -> 31*6 = $BA)
	BNE.b .vanilla_nopop
	LDA.w #MainMap_Path20
	CLC
	RTL
.vanilla:
	PLA
.vanilla_nopop:
	CLC
	ADC.w $1C4F
	RTL

; Hook 2v ($B4C9D8): Upload Pacifica's 12 unique organically integrated Main Map tiles (384 B)
; into freed BG1 VRAM slots, remap the 9 single-use near-duplicate tiles cleanly, and stamp the
; 2x6 winding dirt trail (ty=22..24, Pal 5) + weathered oak cliff ladder (ty=25..27, Pal 4)
; into the freshly decompressed Main Map BG1 tilemap at $7E6180!
Pacifica_MainMap_PatchTiles:
	JSL.l $BB85E5              ; Finish vanilla Layer3_MainMap decompression into $7E4180
	; 1. DMA 12 unique 32-byte tiles from Pacifica_MainMapPath to their VRAM slots (forced blank!)
	LDX.w #$0000
.dma_tile:
	TXA
	ASL
	ASL
	ASL
	ASL                        ; X * 16 = (tile_index * 2) * 16 = tile_index * 32 bytes
	CLC
	ADC.w #Pacifica_MainMapPath
	STA.l !REG_DMA0_SRCL
	LDA.w #$0020               ; 32 bytes per 4bpp tile
	STA.l !REG_DMA0_SIZEL
	LDA.l Pacifica_MainMapPath_VRAM,x
	STA.l !REG_VMADDL
	LDA.w #$1801               ; DMA mode 1 -> $2118/$2119
	STA.l !REG_DMA0_PARAMS
	SEP.b #$20
	LDA.b #(Pacifica_MainMapPath>>16)
	STA.l !REG_DMA0_SRCB
	LDA.b #$80
	STA.l !REG_VMAIN
	LDA.b #$01
	STA.l !REG_MDMAEN
	REP.b #$20
	INX
	INX
	CPX.w #$0018               ; 12 tiles * 2 bytes
	BNE.b .dma_tile
	; 2. Remap the 9 freed single-use opaque tiles in $7E6180 to their near-identical twins
	LDA.w #$F427 : STA.l $7E6180+$0F12   ; ( 9,60) tid 721 -> 39
	LDA.w #$2803 : STA.l $7E6180+$0108   ; ( 4, 4) tid  67 -> 3
	LDA.w #$5AE5 : STA.l $7E6180+$1FAC   ; (54,62) tid 963 -> 741
	LDA.w #$911C : STA.l $7E6180+$1B60   ; (48,45) tid 825 -> 284
	LDA.w #$922E : STA.l $7E6180+$0BF0   ; (24,47) tid 657 -> 558
	LDA.w #$6ACF : STA.l $7E6180+$0F4C   ; ( 6,61) tid 732 -> 719
	LDA.w #$9915 : STA.l $7E6180+$1FAE   ; (55,62) tid 964 -> 277
	LDA.w #$554C : STA.l $7E6180+$0BB2   ; (25,46) tid 643 -> 332
	LDA.w #$974A : STA.l $7E6180+$0BB4   ; (26,46) tid 644 -> 842
	; 3. Stamp 12 unique organically integrated tiles at tx=12..13, ty=22..27 ($7E6180):
	LDA.w #$17FE : STA.l $7E6180+$0598   ; (12,22) dirt trail top-L (Pal 5, tid 1022)
	LDA.w #$17FF : STA.l $7E6180+$059A   ; (13,22) dirt trail top-R (Pal 5, tid 1023)
	LDA.w #$1501 : STA.l $7E6180+$05D8   ; (12,23) dirt trail mid-L (Pal 5, tid 257)
	LDA.w #$16D1 : STA.l $7E6180+$05DA   ; (13,23) dirt trail mid-R (Pal 5, tid 721)
	LDA.w #$1443 : STA.l $7E6180+$0618   ; (12,24) dirt trail bot-L (Pal 5, tid 67)
	LDA.w #$17C3 : STA.l $7E6180+$061A   ; (13,24) dirt trail bot-R (Pal 5, tid 963)
	LDA.w #$1339 : STA.l $7E6180+$0658   ; (12,25) wooden ladder top-L (Pal 4, tid 825)
	LDA.w #$1291 : STA.l $7E6180+$065A   ; (13,25) wooden ladder top-R (Pal 4, tid 657)
	LDA.w #$12DC : STA.l $7E6180+$0698   ; (12,26) wooden ladder mid-L (Pal 4, tid 732)
	LDA.w #$13C4 : STA.l $7E6180+$069A   ; (13,26) wooden ladder mid-R (Pal 4, tid 964)
	LDA.w #$1283 : STA.l $7E6180+$06D8   ; (12,27) wooden ladder bot-L (Pal 4, tid 643)
	LDA.w #$1284 : STA.l $7E6180+$06DA   ; (13,27) wooden ladder bot-R (Pal 4, tid 644)
	RTL

; ============================================================================
; 6. SUNKEN SPRUCE (World 9, Level $31): Water + Enguarde + Underwater HDMA
; ============================================================================

; Hook 2x ($BBA7BA / $BBA826 / $BBA891): Remap custom World 9 SSS entries
; Trampoline inside Bank $FE upper -> full routine in $FE9406..$FEB800 (avoids $FEFFFF limit).
Pacifica_LookupSpriteScript:
	JMP.w Pacifica_LookupSpriteScript_Ext

; Hook 2y ($BBA121): Initialize master water level $050F for Sunken Spruce ($05E5=9, $C0=$31/$97/$98)
;                    and BR1 Surf's Up ($C0=$70)
Pacifica_WaterInitHook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b +
	JMP.w .no_water
+
	LDA.l $7E00C0
	CMP.w #$0031
	BEQ.b .sunken_main
	CMP.w #$0097
	BEQ.b .sunken_bonus
	CMP.w #$0098
	BEQ.b .sunken_bonus
	CMP.w #$0070
	BEQ.b .sunken_bonus
	CMP.w #$0040
	BEQ.b .surfsup_main
	JMP.w .no_water
.surfsup_main:
	; Surf's Up Main ($40): low translucent blue cave water ($0274) across ski dips; starts dry
	LDA.w #$0002
	STA.l $7E0505
	LDA.w #$0274
	STA.l $7E0513
	LDA.w #$0000
	STA.l $7E0515
	STA.l $7E050B
	STA.l $7E0517
	LDA.l $7E05AF
	AND.w #$FDEF                         ; Clear swim ($0010) & poison-reverse ($0200)
	STA.l $7E05AF
	SEC                                  ; -> CODE_BBA12E
	RTL
.sunken_bonus:
	LDA.w #$0002                         ; Fully underwater cave blue-white bubble mode
	STA.l $7E0505
	LDA.w #$0080                         ; Waterline above room top ($0100) -> 100% submerged
	STA.l $7E0513
	LDA.w #$0000
	STA.l $7E0515
	STA.l $7E050B
	LDA.l $7E05AF
	ORA.w #$0010                         ; Start submerged cleanly (no Frame-1 splash SFX)
	STA.l $7E05AF
	SEC                                  ; -> CODE_BBA12E
	RTL
.sunken_main:
	LDA.w #$0002                         ; Underwater cave blue-white bubble mode
	STA.l $7E0505
	LDA.w #!SUNKEN_SPRUCE_WATER_Y        ; GBA wy=360 waterline ($02E0)
	STA.l $7E0513
	LDA.w #$0000
	STA.l $7E0515
	STA.l $7E050B
	; Set $05AF underwater bit ONLY if spawning below $02E0 (Ent 1 Checkpoint / Ent 2 BR1 return)
	LDA.l $7E05B7
	CMP.w #$0001
	BEQ.b .main_wet
	CMP.w #$0002
	BEQ.b .main_wet
	LDA.l $7E05AF
	AND.w #$FFEF                         ; Ent 0 (Start) / Ent 3 (BR2 return): start dry cleanly
	BRA.b .store_af
.main_wet:
	LDA.l $7E05AF
	ORA.w #$0010
.store_af:
	STA.l $7E05AF
	SEC                                  ; -> CODE_BBA12E
	RTL
.no_water:
	LDA.w #$8000
	STA.l $7E050F
	LDA.w #$0000
	STA.l $7E050B
	STA.l $7E050D
	CLC                                  ; -> RTS
	RTL

; Hook 2z ($B3BF9E): Per-Frame swimming trigger + splash SFX + rising underwater bubbles
Pacifica_SwoopyFrameHook:
	JSL.l $B78000                        ; Vanilla CODE_B78000 first
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .done
	LDA.l $7E00C0
	CMP.w #$0031
	BEQ.b .is_sunken
	CMP.w #$0097
	BEQ.b .is_sunken
	CMP.w #$0098
	BNE.b .done
.is_sunken:
	LDA.l $7E050F
	BMI.b .done
	PHB
	PEA.w $0000
	PLB
	PLB                                  ; DB = $00 (mirrors $7E0000..$7E1FFF)
	; Inline CODE_B3CADC: check active Kong Y ($16,x) vs master waterline ($050F)
	LDX.w $04F9
	LDA.b $16,x
	BMI.b .after_swim_check
	CMP.w $050F
	BCC.b .above_water
	LDA.w $0517
	INC
	BEQ.b +
	STA.w $0517
+
	LDA.w #$0010
	TSB.w $05AF
	BNE.b .after_swim_check
.do_splash:
	LDA.w $0777
	AND.w #$2000
	BNE.b +
	LDX.w $04F9
	STX.b $70
	LDY.w #$0028                         ; KongWaterSplash sprite
	JSL.l !ADDR_CODE_BB8585
+
	LDA.w #$0766                         ; Water splash SFX
	JSL.l $B28018
	BRA.b .after_swim_check
.above_water:
	STZ.w $0517
	LDA.w #$0010
	TRB.w $05AF
	BNE.b .do_splash
.after_swim_check:
	JSL.l $BB85BB                        ; Update & render rising underwater bubbles (CODE_BBB426)
	JSR.w .sunken_cam_lookahead
	PLB
.done:
	RTL

; Dynamic vertical camera look-ahead for Sunken Spruce ($31/$97/$98) (DB=$00, M=0, X=0)
.sunken_cam_lookahead:
	LDY.w #$7000                         ; BR1 ($97): centered underwater
	LDA.b $C0
	AND.w #$00FF
	CMP.w #$0031
	BEQ.b .sunken_main_cam
	CMP.w #$0098
	BNE.b .ramp_cam
	; BR2 ($98): swim UP -> Kongs near bottom (look up $9C00); swim DOWN -> Kongs near top (look down $4400)
	LDA.w $04D6
	BIT.w #$0800
	BEQ.b +
	LDA.w #$9C00
	BRA.b .set_br2_tgt
+
	BIT.w #$0400
	BEQ.b .get_br2_tgt
	LDA.w #$4400
.set_br2_tgt:
	STA.w !PAC_SWIM_CAM_TGT
.get_br2_tgt:
	LDA.w !PAC_SWIM_CAM_TGT
	CMP.w #$4400
	BEQ.b +
	CMP.w #$9C00
	BEQ.b +
	LDA.w #$9C00
	STA.w !PAC_SWIM_CAM_TGT
+
	TAY
	BRA.b .ramp_cam
.sunken_main_cam:
	LDY.w #$AC00                         ; Main ($31) above water: vanilla dry camera
	LDA.w $05AF
	BIT.w #$0010
	BEQ.b .ramp_cam
	LDX.w $04F9
	LDA.b $12,x                          ; Active Kong X
	LDY.w #$4400                         ; Descending zones: look down (~156 px below)
	CMP.w #$0280                         ; Trunk 1 + Gap 1 (c=0..11): always descending
	BCC.b .ramp_cam
	CMP.w #$0380                         ; Trunk 2 (c=12..19): down if Y >= $0540 (r>=34), up if Y < $0540 (Letter N -> rope)
	BCS.b .chk_gap2
	LDA.b $16,x
	CMP.w #$0540
	BCS.b .ramp_cam
	LDY.w #$9C00
	BRA.b .ramp_cam
.chk_gap2:
	CMP.w #$0400                         ; Gap 2 (c=20..23): down if Y >= $08C0 (r>=62, O/Checkpoint), else up
	BCS.b .look_up
	LDA.b $16,x
	CMP.w #$08C0
	BCS.b .ramp_cam
.look_up:
	LDY.w #$9C00                         ; Upper Gap 2, Trunk 3, Gap 3, Trunk 4: ascending -> look up (~156 px above)
.ramp_cam:
	CPY.w $04AC
	BEQ.b .done_cam
	BCC.b .cam_dec
	LDA.w $04AC
	CLC
	ADC.w #$0200
	STA.w $04AC
	CPY.w $04AC
	BCS.b .done_cam
	STY.w $04AC
	RTS
.cam_dec:
	LDA.w $04AC
	SEC
	SBC.w #$0200
	STA.w $04AC
	CPY.w $04AC
	BCC.b .done_cam
	STY.w $04AC
.done_cam:
	RTS

; Hook 2aa ($B3F06A): Configure HDMA5 (CGWSEL/CGADSUB), HDMA6 (COLDATA R/G), HDMA7 (COLDATA B)
Pacifica_SunkenHDMA_Init:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	CMP.w #$0031
	BEQ.b .sunken
	CMP.w #$0097
	BEQ.b .sunken
	CMP.w #$0098
	BNE.b .vanilla
.sunken:
	JSR.w Pacifica_SunkenHDMA_BuildTables
	; HDMA5: Mode $01 (2 regs: $2130 CGWSEL, $2131 CGADSUB) <- $7EA200
	LDA.w #$3001 : STA.l $004350
	LDA.w #$A200 : STA.l $004352
	; HDMA6: Mode $02 (2 writes to $2132 COLDATA: Red, Green) <- $7EA220
	LDA.w #$3202 : STA.l $004360
	LDA.w #$A220 : STA.l $004362
	; HDMA7: Mode $00 (1 write to $2132 COLDATA: Blue) <- $7EA240
	LDA.w #$3200 : STA.l $004370
	LDA.w #$A240 : STA.l $004372
	SEP.b #$20
	LDA.b #$7E
	STA.l $004354 : STA.l $004357
	STA.l $004364 : STA.l $004367
	STA.l $004374 : STA.l $004377
	REP.b #$20
	LDA.w #$E001                         ; Enable HDMA channels 5, 6, 7 ($420C = $E0) + MDMA $01
	STA.l $7E04E4
	RTL
.vanilla:
	LDA.w #$0001
	STA.l $7E04E4
	RTL

; Hook 2ab ($B382DF): Run vanilla brightness update, then rebuild Sunken Spruce waterline HDMA tables
Pacifica_SunkenNMI_Hook:
	SEP.b #$20
	LDA.l $7E04EC
	STA.l $002100
	REP.b #$20
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .ret
	LDA.l $7E00C0
	CMP.w #$0031
	BEQ.b .sunken
	CMP.w #$0097
	BEQ.b .sunken
	CMP.w #$0098
	BNE.b .ret
.sunken:
	JSR.w Pacifica_SunkenHDMA_BuildTables
.ret:
	RTL

Pacifica_WaterShimmer:
	db $00,$02,$03,$01

; Builds HDMA5 ($7EA200), HDMA6 ($7EA220), HDMA7 ($7EA240) for waterline Y_scr = $050F - $1973.
; Entry/Exit: 16-bit A (M=0), 16-bit X/Y (X=0), DB preserved.
Pacifica_SunkenHDMA_BuildTables:
	PHB
	PEA.w $7E7E
	PLB
	PLB                                  ; DB = $7E (direct access to $7E0000..$7EFFFF)
	LDA.w $050F
	SEC
	SBC.w $1973
	BMI.b .go_underwater
	BEQ.b .go_underwater
	CMP.w #$00E0
	BCS.b .go_dry
	BRA.b .do_split
.go_underwater:
	JMP.w .all_underwater
.go_dry:
	JMP.w .all_dry
.do_split:
	; Split screen: 1 <= Y_scr <= 223
	LDX.w #$0000
	LDY.w #$0000
	CMP.w #$0080
	BCC.b .emit_dry_rem
	PHA
	SEP.b #$20
	LDA.b #$7F
	STA.w $A200,x
	STA.w $A220,x
	STA.w $A240,y
	LDA.b #$00
	STA.w $A201,x
	STA.w $A202,x
	LDA.b #$20
	STA.w $A221,x
	LDA.b #$40
	STA.w $A222,x
	LDA.b #$80
	STA.w $A241,y
	REP.b #$20
	INX : INX : INX
	INY : INY
	PLA
	SEC
	SBC.w #$007F
.emit_dry_rem:
	SEP.b #$20
	STA.w $A200,x
	STA.w $A220,x
	STA.w $A240,y
	LDA.b #$00
	STA.w $A201,x
	STA.w $A202,x
	LDA.b #$20
	STA.w $A221,x
	LDA.b #$40
	STA.w $A222,x
	LDA.b #$80
	STA.w $A241,y
	INX : INX : INX
	INY : INY
	; Shimmer pulse P = Pacifica_WaterShimmer[(frame >> 3) & 3]
	PHX
	LDA.w $0000
	LSR : LSR : LSR
	AND.b #$03
	REP.b #$20
	AND.w #$0003
	TAX
	SEP.b #$20
	LDA.l Pacifica_WaterShimmer,x
	PLX
	; Entry A: 2 scanlines of bright shimmering cyan-white water surface crest
	PHA
	LDA.b #$02
	STA.w $A200,x
	STA.w $A220,x
	STA.w $A240,y
	LDA.b #$00
	STA.w $A201,x
	LDA.b #$3F
	STA.w $A202,x
	PLA
	PHA
	CLC : ADC.b #$28                     ; R = 8 + P
	STA.w $A221,x
	PLA
	PHA
	CLC : ADC.b #$54                     ; G = 20 + P
	STA.w $A222,x
	PLA
	CLC : ADC.b #$9B                     ; B = 27 + P
	STA.w $A241,y
	INX : INX : INX
	INY : INY
	; Entry B: 4 scanlines of shallow aqua under-surface glow (R=2, G=10, B=18)
	LDA.b #$04
	STA.w $A200,x
	STA.w $A220,x
	STA.w $A240,y
	LDA.b #$00
	STA.w $A201,x
	LDA.b #$3F
	STA.w $A202,x
	LDA.b #$22
	STA.w $A221,x
	LDA.b #$4A
	STA.w $A222,x
	LDA.b #$92
	STA.w $A241,y
	INX : INX : INX
	INY : INY
	; Entry C: Deep underwater body for rest of frame (R=0, G=5, B=11) + terminator
	LDA.b #$01
	STA.w $A200,x
	STA.w $A220,x
	STA.w $A240,y
	LDA.b #$00
	STA.w $A201,x
	STA.w $A203,x
	STA.w $A223,x
	STA.w $A242,y
	LDA.b #$3F
	STA.w $A202,x
	LDA.b #$20
	STA.w $A221,x
	LDA.b #$45
	STA.w $A222,x
	LDA.b #$8B
	STA.w $A241,y
	REP.b #$20
	PLB
	RTS

.all_underwater:
	SEP.b #$20
	LDA.b #$01
	STA.w $A200
	STA.w $A220
	STA.w $A240
	LDA.b #$00
	STA.w $A201
	STA.w $A203
	STA.w $A223
	STA.w $A242
	LDA.b #$3F
	STA.w $A202
	LDA.b #$20
	STA.w $A221
	LDA.b #$45
	STA.w $A222
	LDA.b #$8B
	STA.w $A241
	REP.b #$20
	PLB
	RTS

.all_dry:
	SEP.b #$20
	LDA.b #$01
	STA.w $A200
	STA.w $A220
	STA.w $A240
	LDA.b #$00
	STA.w $A201
	STA.w $A202
	STA.w $A203
	STA.w $A223
	STA.w $A242
	LDA.b #$20
	STA.w $A221
	LDA.b #$40
	STA.w $A222
	LDA.b #$80
	STA.w $A241
	REP.b #$20
	PLB
	RTS

; ============================================================================
; 6f. RIPCURL REEF ($05E5=9, $C0=$35): ALTERNATING CURRENT + CELESTE LEAVES
; ============================================================================
; Hook 2af ($BBA17B): Swap dynamic 7-tile water sprite DMA source for Ripcurl Reef.
; Entry: 16-bit A (M=0). Exit: 8-bit A (M=1) with DMA0 SourceLo/Bank configured.
Pacifica_WaterTilesDMA:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	CMP.w #$0035
	BNE.b .vanilla
	LDA.w #$0000
	STA.l $7E9944                        ; Force fresh Ripcurl Reef state init on Frame 1
	LDA.w #Pacifica_RipcurlLeavesGFX
	STA.l $004302
	SEP.b #$20
	LDA.b #Pacifica_RipcurlLeavesGFX>>16
	STA.l $004304
	RTL
.vanilla:
	LDA.l $C00004
	STA.l $004302
	SEP.b #$20
	LDA.l $C00006
	STA.l $004304
	RTL

; Vertical flutter sine-like wave (signed 8-bit px/frame)
Pacifica_LeafWave:
	db $00,$01,$01,$01,$00,$FF,$FF,$FF
	db $00,$01,$01,$00,$FF,$FF,$00,$00

; 16-frame 3D tumbling leaf sequence: (H/V flip bits $0000/$4000/$8000/$C000) | tile_offset (0..6)
Pacifica_LeafFrames:
	dw $0000,$0001,$0002,$0003,$4004,$0005,$8001,$0006
	dw $8000,$8001,$C002,$8003,$C004,$4005,$4001,$4006

; Exact 30-byte OBJ Palette 0 (CGRAM $81..$8F): vanilla Sprite_HUDNumbers gold (1..5) & red (10..15)
; with colors 6..9 replaced by vivid celeste for Ripcurl Reef's tumbling leaves!
Pacifica_RipcurlOBJPal0:
	dw $00C8,$012E,$1DB5,$027B,$077F
	dw $7FF9,$7F8E,$76C6,$5DC2
	dw $0009,$000C,$0430,$0434,$085F,$05BF

; Hook 2ae ($B3B26D): Per-frame strong alternating left<->right underwater current + 16 celeste leaves.
; Calm zones ONLY at Start, Checkpoint, and End; strong Animal Antics-style cycle everywhere else.
; WRAM ($7E9882..$7E9957, replaces vanilla bubble array):
;   $9882..$98A1: 16 leaf scr_x (0..255)   $98A2..$98C1: 16 leaf scr_y (0..223)
;   $9940: current_vel (-$0130..+$0130)    $9942: cycle_timer (period 512 frames = 8.53s)
;   $9944: init_magic (#$5252)             $9946/$9948: prev_cam_x / prev_cam_y
;   $994A/$994C: dcam_x / dcam_y           $994E: base_leaf_vx (-4..+4)
;   $9950: hflip_mask ($0000 or $4000)     $9952: target_vel
;   $9956: monotonic leaf tumble phase
Pacifica_RipcurlFrameHook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	CMP.w #$0035
	BEQ.b .is_ripcurl
.vanilla:
	JML.l $BB85BB

.is_ripcurl:
	PHB
	PEA.w $7E7E
	PLB
	PLB                                  ; DB = $7E (direct .w access to $7E0000..$7EFFFF)

	; ---- 1. One-time init on level / checkpoint / bonus-return load ----
	LDA.w $9944
	CMP.w #$5252
	BEQ.b .pal_ok
	LDA.w #$5252
	STA.w $9944
	STZ.w $9940                          ; current_vel = 0
	STZ.w $9942                          ; cycle_timer = 0
	STZ.w $9956                          ; tumble_phase = 0
	STZ.w $0507                          ; engine water current = 0
	LDA.w $196D
	STA.w $9946                          ; prev_cam_x
	LDA.w $1973
	STA.w $9948                          ; prev_cam_y
	; Seed 16 leaves spread cleanly across 256x224
	LDX.w #$0000
	LDA.w #$0007                         ; seed X
	STA.w $994A
	LDA.w #$000D                         ; seed Y
	STA.w $994C
.seed_loop:
	LDA.w $994A
	AND.w #$00FF
	STA.w $9882,x
	CLC : ADC.w #$0025                   ; +37 px stride (coprime with 256)
	STA.w $994A
	LDA.w $994C
	CMP.w #$00E0
	BCC.b +
	SEC : SBC.w #$00E0
+
	STA.w $98A2,x
	CLC : ADC.w #$0035                   ; +53 px stride (coprime with 224)
	STA.w $994C
	INX : INX
	CPX.w #$0020
	BCC.b .seed_loop

	; ---- 2. Enqueue 30-byte OBJ Palette 0 (CGRAM $81..$8F) via native $06FC queue ----
	; Touches ONLY OBJ Pal 0 (colors 6..9 -> celeste), leaving BG/sprite palettes & $1D8B untouched!
	LDA.b $E8
	ASL : ASL
	TAX
	LDA.w #Pacifica_RipcurlOBJPal0
	STA.w $06FC,x
	LDA.w #$8100|(Pacifica_RipcurlOBJPal0>>16)
	STA.w $06FE,x
	LDA.b $E8
	INC
	AND.w #$000F
	STA.b $E8
.pal_ok:

	; ---- 3. Compute target current velocity (Calm zones vs strong alternating cycle) ----
	INC.w $9942                          ; Advance global current cycle timer
	LDX.w $04F9                          ; Active Kong / Enguarde sprite ptr
	LDA.w $0012,x                        ; Player XPos
	LDY.w $0016,x                        ; Player YPos

	; Calm Zone 1 (Start alcove $0165,$0828): X < $0260 && Y >= $0760
	CMP.w #$0260
	BCS.b .chk_cp
	CPY.w #$0760
	BCS.b .target_calm
.chk_cp:
	; Calm Zone 2 (Checkpoint chamber $0503,$0205): $0460 <= X < $05A0 && $0160 <= Y < $02B0
	CMP.w #$0460
	BCC.b .chk_end
	CMP.w #$05A0
	BCS.b .chk_end
	CPY.w #$0160
	BCC.b .chk_end
	CPY.w #$02B0
	BCC.b .target_calm
.chk_end:
	; Calm Zone 3 (Exit Door $09E9,$018B): X >= $0930 && Y < $0260
	CMP.w #$0930
	BCC.b .do_cycle
	CPY.w #$0260
	BCC.b .target_calm

.do_cycle:
	; 512-frame cycle (8.53s): 0..191 RIGHT (+$0190), 192..255 breather (0),
	;                          256..447 LEFT (-$0190), 448..511 breather (0).
	LDA.w $9942
	AND.w #$00FF
	CMP.w #$00C0
	BCS.b .target_calm
	LDA.w $9942
	BIT.w #$0100
	BNE.b .target_left
	LDA.w #$0190                         ; Stronger rightward current (+1.56 px/frame)
	BRA.b .store_target
.target_left:
	LDA.w #$FE70                         ; Stronger leftward current (-1.56 px/frame)
	BRA.b .store_target
.target_calm:
	LDA.w #$0000
.store_target:
	STA.w $9952

	; ---- 4. Smoothly ramp current_vel ($9940) toward target_vel ($9952) by +/-$000C/frame ----
	SEC
	SBC.w $9940
	BEQ.b .vel_ready
	BMI.b .ramp_down
	CMP.w #$000C
	BCC.b .snap_target
	LDA.w $9940
	CLC : ADC.w #$000C
	STA.w $9940
	BRA.b .vel_ready
.ramp_down:
	CMP.w #$FFF5                         ; -11..-1 -> snap; <= -12 -> sub 12
	BCS.b .snap_target
	LDA.w $9940
	SEC : SBC.w #$000C
	STA.w $9940
	BRA.b .vel_ready
.snap_target:
	LDA.w $9952
	STA.w $9940
.vel_ready:

	; ---- 5. Apply current_vel to engine $0507 (compensate Enguarde's /2 and /4 divisors) ----
	LDA.w $9940
	LDY.b $7E                            ; $7E == 0: Kongs (1x); $7E != 0: Enguarde
	BEQ.b .store_current
	PHA
	LDX.w $04F9
	LDA.w $002A,x                        ; Enguarde X velocity
	BMI.b .eng_half
	BNE.b .eng_quarter
	LDA.w $001E,x                        ; Facing flags (bit 14 = facing left)
	BIT.w #$4000
	BNE.b .eng_half
.eng_quarter:
	PLA
	ASL : ASL                            ; x4 cancels CODE_B8A101 /4
	BRA.b .store_current
.eng_half:
	PLA
	ASL                                  ; x2 cancels CODE_B8A138 /2
.store_current:
	STA.w $0507

	; ---- 6. Compute camera scroll delta & leaf stream velocity ----
	LDA.w $196D
	SEC : SBC.w $9946
	STA.w $994A                          ; dcam_x
	LDA.w $196D
	STA.w $9946
	LDA.w $1973
	SEC : SBC.w $9948
	STA.w $994C                          ; dcam_y
	LDA.w $1973
	STA.w $9948

	STZ.w $9950                          ; hflip_mask = $0000
	LDA.w $9940
	BEQ.b .vx_zero
	BPL.b .vx_pos
	; Leftward stream
	EOR.w #$FFFF
	INC
	LSR : LSR : LSR : LSR : LSR : LSR    ; |current_vel| / 64 (0..4)
	BNE.b +
	INC                                  ; Min 1 px/frame while blowing
+
	EOR.w #$FFFF
	INC
	STA.w $994E
	LDA.w #$4000
	STA.w $9950                          ; H-flip leaves into leftward stream
	BRA.b .vx_done
.vx_pos:
	LSR : LSR : LSR : LSR : LSR : LSR
	BNE.b +
	INC
+
	STA.w $994E
	BRA.b .vx_done
.vx_zero:
	STZ.w $994E
.vx_done:

	; Advance monotonic leaf tumble phase ($9956) proportional to current strength
	LDA.w $9940
	BEQ.b .tumble_slow
	BPL.b +
	EOR.w #$FFFF
	INC
+
	CMP.w #$00A0
	BCS.b .tumble_fast
	LDA.b $00                            ; Frame counter
	AND.w #$0003
	BNE.b .tumble_done
	INC.w $9956
	INC.w $9956
	BRA.b .tumble_done
.tumble_fast:
	LDA.b $00
	AND.w #$0001
	BNE.b .tumble_done
	INC.w $9956
	INC.w $9956
	BRA.b .tumble_done
.tumble_slow:
	LDA.b $00
	AND.w #$0007
	BNE.b .tumble_done
	INC.w $9956
	INC.w $9956
.tumble_done:

	; ---- 7. Update & render 16 tumbling celeste leaf sprites into OAM ($7E0200..$7E03FF) ----
	LDX.w #$0000
	LDY.b $82                            ; Current OAM write pointer
.leaf_loop:
	CPY.w #$0400
	BCC.b +
	JMP.w .oam_done
+

	; Update X (world-scroll + stream velocity + foreground parallax boost)
	LDA.w $9882,x
	SEC : SBC.w $994A
	CLC : ADC.w $994E
	PHA
	TXA
	BIT.w #$0002
	BNE.b .no_fg_boost
	LDA.w $994E
	BEQ.b .no_fg_boost
	BMI.b .fg_left
	PLA
	INC
	BRA.b .wrap_x
.fg_left:
	PLA
	DEC
	BRA.b .wrap_x
.no_fg_boost:
	PLA
.wrap_x:
	AND.w #$00FF
	STA.w $9882,x

	; Update Y (world-scroll + organic wave flutter, wrapped 0..223)
	TXA
	CLC : ADC.w $9956
	LSR
	AND.w #$000F
	PHX
	TAX
	LDA.l Pacifica_LeafWave,x
	PLX
	AND.w #$00FF
	CMP.w #$0080
	BCC.b +
	ORA.w #$FF00
+
	CLC : ADC.w $98A2,x
	SEC : SBC.w $994C
	BPL.b .y_nonneg
	CLC : ADC.w #$00E0
	BRA.b .y_store
.y_nonneg:
	CMP.w #$00E0
	BCC.b .y_store
	SEC : SBC.w #$00E0
.y_store:
	STA.w $98A2,x

	; Write OAM X & Y (both strictly 0..255 / 0..223 -> high-table X bit 8 = 0, 8x8)
	SEP.b #$20
	LDA.w $9882,x
	STA.w $0000,y
	LDA.w $98A2,x
	STA.w $0001,y
	REP.b #$20

	; Write OAM Tile + Attr (Pal 0 celeste, Pri 3 fg / Pri 2 mid, H/V tumbling flips)
	TXA
	CLC : ADC.w $9956
	AND.w #$001E
	PHX
	TAX
	LDA.w $18AB
	CLC : ADC.l Pacifica_LeafFrames,x
	PLX
	EOR.w $9950
	PHA
	TXA
	BIT.w #$0002
	BNE.b .mid_pri
	PLA
	ORA.w #$3000                         ; Foreground leaf: Priority 3
	BRA.b .emit_tile
.mid_pri:
	PLA
	ORA.w #$2000                         ; Mid-ground leaf: Priority 2
.emit_tile:
	STA.w $0002,y
	INY : INY : INY : INY

	INX : INX
	CPX.w #$0020
	BCS.b .oam_done
	JMP.w .leaf_loop

.oam_done:
	STY.b $82
	PLB
	RTL

; Hook 2ap ($BB9EE1): Install 4-trunk sprite priority callback for Sunken Spruce ($31/$97/$98)
; Entry: M=0, X=0, DB=$BB. Leaves vanilla Forest levels 100% untouched.
Pacifica_InitTrunkPriority:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0031
	BEQ.b .sunken
	CMP.w #$0097
	BEQ.b .sunken
	CMP.w #$0098
	BNE.b .vanilla
.sunken:
	LDA.w #Pacifica_SunkenTrunkPriority
	STA.w $18B1
	LDA.w #Pacifica_SunkenTrunkPriority>>16
	STA.w $18B3
	RTL
.vanilla:
	LDA.w #$9F1F                         ; Vanilla CODE_BB9F1F lo/hi
	STA.w $18B1
	LDA.w #$00BB                         ; Vanilla bank $BB
	STA.w $18B3
	RTL

; Per-sprite trunk priority callback for Sunken Spruce (replaces CODE_BB9F1F)
; Preserves DB because Bank $FE does not mirror WRAM at $0000..$1FFF.
Pacifica_SunkenTrunkPriority:
	PHB
	LDY.w #Pacifica_SunkenTrunkBounds
	LDA.b $C0
	AND.w #$00FF
	CMP.w #$0098
	BNE.b +
	LDY.w #Pacifica_SunkenBR2TrunkBounds
+
	PHK
	PLB
	LDX.b $70
	LDA.b $12,x
.loop:
	CMP.w $0000,y
	BCC.b .outside
	CMP.w $0002,y
	BCC.b .inside
	INY : INY : INY : INY
	BRA.b .loop
.inside:
	LDA.b $1E,x
	AND.w #$CFFF
	ORA.w #$2000                         ; OAM Priority 2: behind foreground trunk bark/doorways ($2000)
	STA.b $1E,x
	PLB
	RTL
.outside:
	LDA.b $1E,x
	ORA.w #$3000                         ; OAM Priority 3: in front of branches/leaves
	STA.b $1E,x
	PLB
	RTL

Pacifica_SunkenTrunkBounds:
	dw $0110,$01F0, $0290,$0370, $0410,$04F0, $0590,$0670, $FFFF
Pacifica_SunkenBR2TrunkBounds:
	dw $0100,$01D0, $0270,$02C8, $FFFF

; Hook 2al ($B3C25C & $B3C27B): GBA 3-tier water level for Dingy Drain-Pipe Main ($3F),
; 2-tier for BR1 ($94), and dry ($8000) for BR2 ($95), with smooth GBA-style drain/rise animation!
Pacifica_DingyWaterHook:
	JSL.l $B78000                  ; Original replaced call
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b +
	RTL
+
	LDA.l $0000C0
	AND.w #$00FF
	CMP.w #$003F : BEQ.b .main
	CMP.w #$0094 : BEQ.b .br1
	CMP.w #$0095 : BEQ.b .br2
	CMP.w #$0070 : BNE.b + : JMP.w .surfsup_br1_cam : +
	RTL
.br2:
	LDA.w #$8000                   ; BR2 Dingy: 100% dry 4-cannon star room
	STA.l $7E050F
	STA.l $7E0513
	LDA.l $7E05AF
	AND.w #$FFEF                   ; Ensure Kong never enters swim state on Frame 0
	STA.l $7E05AF
	RTL
.br1:
	LDA.l $0004F9
	BNE.b +
	RTL
+
	TAX
	LDA.l $7E0016,x                ; Active Kong Y
	CMP.w #$0300
	BCC.b .br1_top
	LDA.w #$048A                   ; Lower BR1 dry (GBA wy=680)
	LDY.w #$0004
	BRA.b .glide
.br1_top:
	LDA.w #$01C0                   ; Upper BR1 flooded (GBA wy=145)
	LDY.w #$0004
	BRA.b .glide
.main:
	LDA.l $0004F9
	BEQ.b .done
	TAX
	LDA.l $7E0016,x                ; Active Kong Y
	CMP.w #$05A0
	BCC.b .tier1
	CMP.w #$0620
	BCS.b .chk_tier2
	LDA.l $7E0012,x                ; Active Kong X (keep sloped right pipe to Letter K flooded!)
	CMP.w #$0240
	BCS.b .tier1
.chk_tier2:
	LDA.l $7E0016,x
	CMP.w #$0AE0
	BCC.b .tier2
	LDA.w #$0C85                   ; Tier 3 (Bottom pipe dry, GBA wy=2220)
	LDY.w #$0005
	BRA.b .glide
.tier2:
	LDA.w #$07C5                   ; Tier 2 (Checkpoint pipe dry, Enguarde/Lurchin maze flooded, GBA wy=1300)
	LDY.w #$0004
	BRA.b .glide
.tier1:
	LDA.w #$042D                   ; Tier 1 (Start/Koin pipes dry, mid-upper pipe flooded, GBA wy=610)
	LDY.w #$0004
.glide:
	; A = target_Y, Y = step_px (4 or 5). $7E0515 == 0 on initial level load -> snap cleanly on frame 0!
	PHA
	LDA.l $7E0515
	BNE.b .animate
	LDA.w #$0001
	STA.l $7E0515
	PLA
	STA.l $7E050F
	STA.l $7E0513
.done:
	RTL
.animate:
	PLA                            ; A = target_Y
	CMP.l $7E050F
	BEQ.b .done
	BCC.b .rise                    ; target_Y < $050F -> raise water upward
	; Drain downward: new = $050F + Y, clamped to target_Y
	PHA
	TYA
	CLC
	ADC.l $7E050F
	CMP.b $01,s
	BCC.b .store_drain
	LDA.b $01,s
.store_drain:
	STA.l $7E050F
	STA.l $7E0513
	PLA
	PHX
	LDA.l $7E04F9
	BEQ.b .done_drain_pull
	TAX
	LDA.l $7E0038,x
	CMP.w #$0018                   ; In swimming state ($0018)?
	BNE.b .done_drain_pull
	LDA.l $7E0028,x
	AND.w #$0101                   ; Not touching ground?
	BNE.b .done_drain_pull
	LDA.l $7E002E,x
	BMI.b .set_pull_min
	CLC
	ADC.w #$0100
	CMP.w #$0380
	BCC.b .store_pull
	LDA.w #$0380
	BRA.b .store_pull
.set_pull_min:
	LDA.w #$0180
.store_pull:
	STA.l $7E002E,x
.done_drain_pull:
	PLX
	RTL
.rise:
	; Raise upward: new = $050F - Y, clamped to target_Y
	PHA
	TYA
	STA.l $7E0513                  ; Temporary scratch for Y step (overwritten immediately below!)
	LDA.l $7E050F
	SEC
	SBC.l $7E0513
	BMI.b .clamp_rise
	CMP.b $01,s
	BCS.b .store_rise
.clamp_rise:
	LDA.b $01,s
.store_rise:
	STA.l $7E050F
	STA.l $7E0513
	PLA
	RTL
.surfsup_br1_cam:
	; Surf's Up BR1 ($70): swim UP -> look up ($9C00, Kongs near bottom); swim DOWN -> look down ($4400, Kongs near top)
	LDA.l $7E04D6
	BIT.w #$0800
	BEQ.b +
	LDA.w #$9C00
	BRA.b .set_su_tgt
+
	BIT.w #$0400
	BEQ.b .get_su_tgt
	LDA.w #$4400
.set_su_tgt:
	STA.l $7E0000+!PAC_SWIM_CAM_TGT
.get_su_tgt:
	LDA.l $7E0000+!PAC_SWIM_CAM_TGT
	CMP.w #$4400
	BEQ.b +
	CMP.w #$9C00
	BEQ.b +
	LDA.w #$9C00
	STA.l $7E0000+!PAC_SWIM_CAM_TGT
+
	TAY
	LDA.l $7E04AC
	CMP.l $7E0000+!PAC_SWIM_CAM_TGT
	BEQ.b .su_cam_done
	BCC.b .su_cam_inc
	SEC
	SBC.w #$0200
	CMP.l $7E0000+!PAC_SWIM_CAM_TGT
	BCS.b .su_cam_store
	TYA
	BRA.b .su_cam_store
.su_cam_inc:
	CLC
	ADC.w #$0200
	CMP.l $7E0000+!PAC_SWIM_CAM_TGT
	BCC.b .su_cam_store
	TYA
.su_cam_store:
	STA.l $7E04AC
.su_cam_done:
	RTL

; Hook 2at ($B3C2C4): Align DrainPipe BG2/BG3 frothy water-surface V-scroll to dynamic $050F in Dingy ($3F/$94)
Pacifica_WaterVScrollHook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$003F
	BEQ.b .dingy
	CMP.w #$0094
	BNE.b .vanilla
.dingy:
	LDA.l $7E1973
	SEC
	SBC.l $7E050F
	CLC
	ADC.w #$000C
	RTL
.vanilla:
	LDA.l $7E1973
	CLC
	ADC.w #$000C
	RTL

; Hook 2au ($B39656): NMI HW Window1/Window2 masking for BG3 water surface in Dingy ($3F/$94) & Surf's Up ($40)
; Entry: M=0, X=0, X=$0000, Window1/2 already cleared to $00FF. Preserves $1A, $1C, $1E and DBR.
Pacifica_DingyWaterWinHook:
	PHB
	LDA.b $1A : PHA
	LDA.b $1C : PHA
	LDA.b $1E : PHA
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$003F
	BEQ.b .dingy_main
	CMP.w #$0094
	BEQ.b .dingy_br1
.done:
	PLA : STA.b $1E
	PLA : STA.b $1C
	PLA : STA.b $1A
	PLB
	RTL
.vanilla:
	PHK
	PLB
	LDY.w #$0000
.van_loop:
	CPX.w #$0004
	BCS.b .done
	LDA.w .van_tbl,y
	BMI.b .done
	STA.b $1A
	CLC
	ADC.w #$005F
	STA.b $1C
	INY : INY
	JSR.w .emit_window
	BRA.b .van_loop
.van_tbl:
	dw $0160,$0360,$0660,$0760,$0860,$0960,$0A60,$FFFF
.dingy_main:
	LDA.l $7E050F
	SEC
	SBC.w #$0100
	BMI.b .done
	LSR : LSR : LSR : LSR : LSR
	CMP.w #93
	BCS.b .done
	STX.b $1E
	ASL
	TAX
	LDA.l Pacifica_DingyMain_WaterWinPtrs,x
	TAY
	LDX.b $1E
	BRA.b .span_enter
.dingy_br1:
	LDA.l $7E050F
	SEC
	SBC.w #$0100
	BMI.b .done
	LSR : LSR : LSR : LSR : LSR
	CMP.w #30
	BCS.b .done
	STX.b $1E
	ASL
	TAX
	LDA.l Pacifica_DingyBR1_WaterWinPtrs,x
	TAY
	LDX.b $1E
.span_enter:
	PEA.w ((Pacifica_DingyMain_WaterWinPtrs>>16)|((Pacifica_DingyMain_WaterWinPtrs>>8)&$FF00))&$FF00|(Pacifica_DingyMain_WaterWinPtrs>>16)
	PLB
	PLB                                  ; DB = Bank of Dingy_WaterWin.inc ($FC)
.span_loop:
	CPX.w #$0004
	BCC.b +
.done_j:
	JMP.w .done
+
	LDA.w $0000,y
	BMI.b .done_j                  ; $FFFF terminator
	STA.b $1A
	INY : INY
	LDA.w $0000,y
	STA.b $1C
	INY : INY
	JSR.w .emit_window
	BRA.b .span_loop
.emit_window:
	; Input: $1A=left_x, $1C=right_x, X=0 or 2 (HW Window1=$2126, Window2=$2128). Returns M=0, X=0.
	LDA.b $1C
	SEC
	SBC.l $7E196D
	BMI.b .ew_skip
	CMP.w #$0100
	BCC.b +
	LDA.w #$00FF
+
	STA.b $1C
	LDA.b $1A
	SEC
	SBC.l $7E196D
	BPL.b +
	LDA.w #$0000
	BRA.b .ew_ok
+
	CMP.w #$0100
	BCS.b .ew_skip
.ew_ok:
	STA.b $1A
	SEP.b #$20
	LDA.b $1A
	STA.l $002126,x
	LDA.b $1C
	STA.l $002127,x
	REP.b #$20
	INX
	INX
.ew_skip:
	RTS

; Tile vanilla BG3 frothy water-surface foam across all 32 columns of VRAM $7000..$705F
; (called during forced blank at $BB99FA) so shafts at ANY X mod 256 show crisp foam!
; Entry/Exit: M=0, X=0, preserves X, Y, and $1A.
Pacifica_TileDingyBG3Foam:
	PHX
	PHY
	LDA.b $1A : PHA
	SEP.b #$20
	LDA.b #$80
	STA.l $002115                  ; VMAIN: word increment on $2119 write
	REP.b #$20
	LDA.w #$7000
	STA.l $002116                  ; VMADD = $7000 (BG3 rows 0..2)
	LDY.w #$0000
.row_loop:
	TYA
	CLC
	ADC.w #$0010
	STA.b $1A                      ; End offset for this 8-tile row
	LDX.w #$0004                   ; Repeat 8-tile pattern 4 times = 32 columns
.rep_loop:
	PHX
	TYX
.w8_loop:
	LDA.l Pacifica_DingyFoamRows,x
	STA.l $002118
	INX
	INX
	CPX.b $1A
	BNE.b .w8_loop
	PLX
	DEX
	BNE.b .rep_loop
	LDA.b $1A
	TAY
	CPY.w #$0030
	BNE.b .row_loop
	PLA : STA.b $1A
	PLY
	PLX
	RTS

Pacifica_DingyFoamRows:
	dw $31DB,$35DC,$35DD,$31DE,$35DF,$35E0,$31E1,$31E2
	dw $35E7,$35E8,$35E9,$39EA,$39EB,$39EC,$39ED,$39EE
	dw $39F5,$3DF6,$3DF7,$3DF8,$3DF9,$3DFA,$3DFB,$3DFC

; Hook 2av ($B89F85): Exit swimming into falling when draining water leaves Kong in mid-air
; Entry/Exit: M=0, X=0, X=Kong slot ($70). Returns Z=0 (exit swim) or Z=1 (stay swim).
Pacifica_SwimExitAirHook:
	LDA.b $28,x
	AND.w #$0101
	BNE.b .exit_swim
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .stay_swim
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$003F
	BEQ.b .chk_air
	CMP.w #$0094
	BNE.b .stay_swim
.chk_air:
	LDA.l $7E050F
	BMI.b .exit_swim               ; $050F >= $8000 (dry) -> exit swim
	SEC
	SBC.b $16,x                    ; A = $050F - Kong_Y
	BMI.b .stay_swim               ; Kong_Y > $050F (still submerged/bobbing at surface)
	CMP.w #$0006                   ; Waterline >= 6 px below Kong -> drop into falling!
	BCS.b .exit_swim
.stay_swim:
	LDA.w #$0000
	RTL
.exit_swim:
	LDA.w #$0001
	RTL

warnpc $FEFFFF

; ============================================================================
; 8a. BANK $FE PACIFICA HOOK ROUTINES & SUNKEN SPRUCE SPRITES ($FE8AEE..$FE93FF - 2,322 B)
; ============================================================================
org $FE8AEE

; Hook 2ag ($BB97C6): Level Header redirect for World 9 Dingy ($3F/$94/$95), Stormy ($26/$68/$69), Sunken ($31/$97/$98)
; Entry: DB=$FD, M=0, X=0, Y=level_id*2. Preserves X.
Pacifica_LevelHeaderHook:
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b + : JMP.w .vanilla : +
	TYA
	CMP.w #$007E : BNE.b + : LDY.w #Pacifica_DingyMain_Header  : RTL : +
	CMP.w #$0128 : BNE.b + : LDY.w #Pacifica_DingyBR1_Header   : RTL : +
	CMP.w #$012A : BNE.b + : LDY.w #Pacifica_DingyBR2_Header   : RTL : +
	CMP.w #$004C : BNE.b + : LDY.w #Pacifica_StormyMain_Header : RTL : +
	CMP.w #$00D0 : BNE.b + : LDY.w #Pacifica_StormyBR1_Header  : RTL : +
	CMP.w #$00D2 : BNE.b + : LDY.w #Pacifica_StormyBR2_Header  : RTL : +
	CMP.w #$0062 : BNE.b + : LDY.w #Pacifica_SunkenMain_Header : RTL : +
	CMP.w #$012E : BNE.b + : LDY.w #Pacifica_SunkenBR1_Header  : RTL : +
	CMP.w #$0130 : BNE.b + : LDY.w #Pacifica_SunkenBR2_Header  : RTL : +
	CMP.w #$0094 : BNE.b + : LDY.w #Pacifica_CliffMain_Header   : RTL : +
	CMP.w #$0132 : BNE.b + : LDY.w #Pacifica_CliffBR1_Header    : RTL : +
	CMP.w #$0134 : BNE.b + : LDY.w #Pacifica_CliffBR2_Header    : RTL : +
	CMP.w #$006A : BNE.b + : LDY.w #Pacifica_RipcurlMain_Header : RTL : +
	CMP.w #$00C8 : BNE.b + : LDY.w #Pacifica_RipcurlBR1_Header  : RTL : +
	CMP.w #$00CA : BNE.b + : LDY.w #Pacifica_RipcurlBR2_Header  : RTL : +
	CMP.w #$0080 : BNE.b + : LDY.w #Pacifica_SurfsUpMain_Header : RTL : +
	CMP.w #$00E0 : BNE.b + : LDY.w #Pacifica_SurfsUpBR1_Header  : RTL : +
	CMP.w #$00E2 : BNE.b + : LDY.w #Pacifica_SurfsUpBR2_Header  : RTL : +
.vanilla:
	LDA.w $0000,y
	TAY
	RTL

; Hook 2ah ($B7F293): Tilemap Descriptor redirect for World 9 Dingy ($3F/$94/$95), Stormy ($26/$68/$69), Sunken ($31/$97/$98)
; Entry: DB=$B7, M=0, X=0, Y=tilemap_id*4. Returns X=desc offset in $B7, A=stride routine.
Pacifica_TilemapDescHook:
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b + : JMP.w .vanilla : +
	LDA.l $0000C0
	AND.w #$00FF
	CMP.w #$003F : BNE.b + : JMP.w .dingy   : +
	CMP.w #$0094 : BNE.b + : JMP.w .dingy   : +
	CMP.w #$0095 : BNE.b + : JMP.w .dingy   : +
	CMP.w #$0026 : BNE.b + : JMP.w .stormy  : +
	CMP.w #$0068 : BNE.b + : JMP.w .stormy  : +
	CMP.w #$0069 : BNE.b + : JMP.w .stormy  : +
	CMP.w #$0031 : BNE.b + : JMP.w .sunken  : +
	CMP.w #$0097 : BNE.b + : JMP.w .sunken  : +
	CMP.w #$0098 : BNE.b + : JMP.w .sunken  : +
	CMP.w #$004A : BNE.b + : JMP.w .cliff   : +
	CMP.w #$0099 : BNE.b + : JMP.w .cliff   : +
	CMP.w #$009A : BNE.b + : JMP.w .cliff   : +
	CMP.w #$0035 : BNE.b + : JMP.w .ripcurl : +
	CMP.w #$0064 : BNE.b + : JMP.w .ripcurl : +
	CMP.w #$0065 : BNE.b + : JMP.w .ripcurl : +
	CMP.w #$0040 : BNE.b + : JMP.w .surfsup : +
	CMP.w #$0071 : BNE.b + : JMP.w .surfsup : +
	CMP.w #$0070 : BNE.b + : JMP.w .surfsup_br1 : +
.vanilla:
	LDX.w $B01B,y
	LDA.w $B01D,y
	RTL
.dingy:
	LDX.w #Pacifica_Dingy_TilemapDesc
	LDA.w #$CC25                   ; CODE_B7CC25 (stride 96 = Mode 9)
	RTL
.stormy:
	LDX.w #Pacifica_Stormy_TilemapDesc
	LDA.w #$CD1F                   ; CODE_B7CD1F (height 16 col-major = Mode 0)
	RTL
.sunken:
	LDX.w #Pacifica_Sunken_TilemapDesc
	LDA.w #$CB2B                   ; CODE_B7CB2B (stride 80 = Mode 7)
	RTL
.cliff:
	LDX.w #Pacifica_Cliff_TilemapDesc
	LDA.w #$C942                   ; CODE_B7C942 (stride 32 = Mode 4)
	RTL
.ripcurl:
	LDX.w #Pacifica_Ripcurl_TilemapDesc
	LDA.w #$CB2B                   ; CODE_B7CB2B (stride 80 = Mode 7)
	RTL
.surfsup:
	LDX.w #Pacifica_SurfsUp_TilemapDesc
	LDA.w #$CD1F                   ; CODE_B7CD1F (height 16 col-major = Mode 8)
	RTL
.surfsup_br1:
	LDX.w #Pacifica_SurfsUpBR1_TilemapDesc
	LDA.w #$CB2B                   ; CODE_B7CB2B (stride 80 = Mode 7)
	RTL

; Hook 2an ($B3BF9A): Redirect Mode 4 scroll ($B7C726) -> Mode 7 scroll ($B7C2A3) for Sunken Spruce ($31/$97/$98)
Pacifica_SunkenScrollHook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .mode4
	LDA.l $7E00C0
	CMP.w #$0031 : BEQ.b .mode7
	CMP.w #$0097 : BEQ.b .mode7
	CMP.w #$0098 : BEQ.b .mode7
.mode4:
	JML.l $B7C726                  ; Vanilla Mode 4 BG1 scroll (stride 32)
.mode7:
	JML.l $B7C2A3                  ; Vanilla Mode 7 BG1 scroll (stride 80, dynamic $1969 VRAM)

; Hook 2ao ($B3C0F4): Dynamic 4-trunk BG2 window masks ($2126..$2129) for Sunken Spruce ($31/$97/$98)
; Entry/Exit at $B3C1B8: M=0, X=0, DB=$B3. Leaves vanilla Forest levels 100% untouched.
Pacifica_SunkenWindowsHook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0098
	BEQ.b .br2
	CMP.w #$0031
	BEQ.b .main_or_br1
	CMP.w #$0097
	BEQ.b .main_or_br1
.vanilla:
	LDA.w #$0158                   ; Displaced CODE_B3C0F4 instructions
	STA.b $1A
	JML.l $B3C0F9
.br2:
	; BR2 (13x26): Trunk 1 ($0100..$01C7), Trunk 2 ($0278..$02BF)
	LDY.w #$0100 : LDA.w #$01C7 : JSR.w .calc_win : STA.l $002126
	LDY.w #$0278 : LDA.w #$02BF : JSR.w .calc_win : STA.l $002128
	JML.l $B3C1B8
.main_or_br1:
	; 4 periodic trunks: T1 ($0118..$01E7), T2 ($0298..$0367), T3 ($0418..$04E7), T4 ($0598..$0667)
	LDA.l $7E196D
	CMP.w #$01E8
	BCS.b .chk_mid
	LDY.w #$0118 : LDA.w #$01E7 : JSR.w .calc_win : STA.l $002126
	LDY.w #$0298 : LDA.w #$0367 : JSR.w .calc_win : STA.l $002128
	JML.l $B3C1B8
.chk_mid:
	CMP.w #$0368
	BCS.b .right_pair
	LDY.w #$0298 : LDA.w #$0367 : JSR.w .calc_win : STA.l $002126
	LDY.w #$0418 : LDA.w #$04E7 : JSR.w .calc_win : STA.l $002128
	JML.l $B3C1B8
.right_pair:
	LDY.w #$0418 : LDA.w #$04E7 : JSR.w .calc_win : STA.l $002126
	LDY.w #$0598 : LDA.w #$0667 : JSR.w .calc_win : STA.l $002128
	JML.l $B3C1B8

; Helper: Y = world win_left, A = world win_right -> 16-bit A = (WH_R << 8) | WH_L
.calc_win:
	SEC
	SBC.l $7E196D
	BMI.b .win_off
	CMP.w #$0100
	BCC.b +
	LDA.w #$00FF
+	XBA
	AND.w #$FF00
	STA.b $1A
	TYA
	SEC
	SBC.l $7E196D
	BMI.b .left_zero
	CMP.w #$0100
	BCS.b .win_off
	ORA.b $1A
	RTS
.left_zero:
	LDA.b $1A
	RTS
.win_off:
	LDA.w #$00FF                   ; WH_L = $FF > WH_R = $00 disables window cleanly
	RTS

; Hook 2ai ($BBA41D): SpriteData loader 1 redirect (DB=$FE, M=0, X=0, A=level_id)
; Must return A=Bank $FE offset with Z flag matching A==0!
Pacifica_SpriteDataHook_Y:
	ASL
	TAY
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b + : JMP.w .vanilla : +
	TYA
	CMP.w #$007E : BNE.b + : LDA.w #Pacifica_DingyMain_Sprites  : RTL : +
	CMP.w #$0128 : BNE.b + : LDA.w #Pacifica_DingyBR1_Sprites   : RTL : +
	CMP.w #$012A : BNE.b + : LDA.w #Pacifica_DingyBR2_Sprites   : RTL : +
	CMP.w #$004C : BNE.b + : LDA.w #Pacifica_StormyMain_Sprites : RTL : +
	CMP.w #$00D0 : BNE.b + : LDA.w #Pacifica_StormyBR1_Sprites  : RTL : +
	CMP.w #$00D2 : BNE.b + : LDA.w #Pacifica_StormyBR2_Sprites  : RTL : +
	CMP.w #$0062 : BNE.b + : LDA.w #Pacifica_SunkenMain_Sprites : RTL : +
	CMP.w #$012E : BNE.b + : LDA.w #Pacifica_SunkenBR1_Sprites  : RTL : +
	CMP.w #$0130 : BNE.b + : LDA.w #Pacifica_SunkenBR2_Sprites  : RTL : +
	CMP.w #$0094 : BNE.b + : LDA.w #Pacifica_CliffMain_Sprites   : RTL : +
	CMP.w #$0132 : BNE.b + : LDA.w #Pacifica_CliffBR1_Sprites    : RTL : +
	CMP.w #$0134 : BNE.b + : LDA.w #Pacifica_CliffBR2_Sprites    : RTL : +
	CMP.w #$006A : BNE.b + : LDA.w #Pacifica_RipcurlMain_Sprites : RTL : +
	CMP.w #$00C8 : BNE.b + : LDA.w #Pacifica_RipcurlBR1_Sprites  : RTL : +
	CMP.w #$00CA : BNE.b + : LDA.w #Pacifica_RipcurlBR2_Sprites  : RTL : +
	CMP.w #$0080 : BNE.b + : LDA.w #Pacifica_SurfsUpMain_Sprites : RTL : +
	CMP.w #$00E0 : BNE.b + : LDA.w #Pacifica_SurfsUpBR1_Sprites  : RTL : +
	CMP.w #$00E2 : BNE.b + : LDA.w #Pacifica_SurfsUpBR2_Sprites  : RTL : +
.vanilla:
	LDA.w $0000,y
	RTL

; Hook 2aj ($BBA64C): SpriteData loader 2 redirect (M=0, X=0, X=level_id*2)
; Must return A=Bank $FE offset with Z flag matching A==0!
Pacifica_SpriteDataHook_X:
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b + : JMP.w .vanilla : +
	TXA
	CMP.w #$007E : BNE.b + : LDA.w #Pacifica_DingyMain_Sprites   : RTL : +
	CMP.w #$0128 : BNE.b + : LDA.w #Pacifica_DingyBR1_Sprites    : RTL : +
	CMP.w #$012A : BNE.b + : LDA.w #Pacifica_DingyBR2_Sprites    : RTL : +
	CMP.w #$004C : BNE.b + : LDA.w #Pacifica_StormyMain_Sprites  : RTL : +
	CMP.w #$00D0 : BNE.b + : LDA.w #Pacifica_StormyBR1_Sprites   : RTL : +
	CMP.w #$00D2 : BNE.b + : LDA.w #Pacifica_StormyBR2_Sprites   : RTL : +
	CMP.w #$0062 : BNE.b + : LDA.w #Pacifica_SunkenMain_Sprites  : RTL : +
	CMP.w #$012E : BNE.b + : LDA.w #Pacifica_SunkenBR1_Sprites   : RTL : +
	CMP.w #$0130 : BNE.b + : LDA.w #Pacifica_SunkenBR2_Sprites   : RTL : +
	CMP.w #$0094 : BNE.b + : LDA.w #Pacifica_CliffMain_Sprites   : RTL : +
	CMP.w #$0132 : BNE.b + : LDA.w #Pacifica_CliffBR1_Sprites    : RTL : +
	CMP.w #$0134 : BNE.b + : LDA.w #Pacifica_CliffBR2_Sprites    : RTL : +
	CMP.w #$006A : BNE.b + : LDA.w #Pacifica_RipcurlMain_Sprites : RTL : +
	CMP.w #$00C8 : BNE.b + : LDA.w #Pacifica_RipcurlBR1_Sprites  : RTL : +
	CMP.w #$00CA : BNE.b + : LDA.w #Pacifica_RipcurlBR2_Sprites  : RTL : +
	CMP.w #$0080 : BNE.b + : LDA.w #Pacifica_SurfsUpMain_Sprites : RTL : +
	CMP.w #$00E0 : BNE.b + : LDA.w #Pacifica_SurfsUpBR1_Sprites  : RTL : +
	CMP.w #$00E2 : BNE.b + : LDA.w #Pacifica_SurfsUpBR2_Sprites  : RTL : +
.vanilla:
	LDA.l $FE0000,x
	RTL

; Hook 2ak ($B7E507): BananaFormations loader redirect (M=0, X=0, X=level_id*2)
; Sets $1C = formation count, X = offset from $ECD002 inside Bank $EC.
Pacifica_BananaDataHook:
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b +
	JMP.w .vanilla
+	TXA
	CMP.w #$007E : BNE.b +
	LDA.w #((Pacifica_DingyMain_Bananas_End-Pacifica_DingyMain_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_DingyMain_Bananas-$ECD002)
	RTL
+	CMP.w #$0128 : BNE.b +
	LDA.w #((Pacifica_DingyBR1_Bananas_End-Pacifica_DingyBR1_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_DingyBR1_Bananas-$ECD002)
	RTL
+	CMP.w #$012A : BNE.b +
	LDA.w #((Pacifica_DingyBR2_Bananas_End-Pacifica_DingyBR2_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_DingyBR2_Bananas-$ECD002)
	RTL
+	CMP.w #$004C : BNE.b +
	LDA.w #((Pacifica_StormyMain_Bananas_End-Pacifica_StormyMain_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_StormyMain_Bananas-$ECD002)
	RTL
+	CMP.w #$0062 : BNE.b +
	LDA.w #((Pacifica_SunkenMain_Bananas_End-Pacifica_SunkenMain_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_SunkenMain_Bananas-$ECD002)
	RTL
+	CMP.w #$012E : BNE.b +
	LDA.w #((Pacifica_SunkenBR1_Bananas_End-Pacifica_SunkenBR1_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_SunkenBR1_Bananas-$ECD002)
	RTL
+	CMP.w #$0130 : BNE.b +
	LDA.w #((Pacifica_SunkenBR2_Bananas_End-Pacifica_SunkenBR2_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_SunkenBR2_Bananas-$ECD002)
	RTL
+	CMP.w #$0094 : BNE.b +
	LDA.w #((Pacifica_CliffMain_Bananas_End-Pacifica_CliffMain_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_CliffMain_Bananas-$ECD002)
	RTL
+	CMP.w #$0132 : BNE.b +
	LDA.w #((Pacifica_CliffBR1_Bananas_End-Pacifica_CliffBR1_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_CliffBR1_Bananas-$ECD002)
	RTL
+	CMP.w #$006A : BNE.b +
	LDA.w #((Pacifica_RipcurlMain_Bananas_End-Pacifica_RipcurlMain_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_RipcurlMain_Bananas-$ECD002)
	RTL
+	CMP.w #$00C8 : BNE.b +
	LDA.w #((Pacifica_RipcurlBR1_Bananas_End-Pacifica_RipcurlBR1_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_RipcurlBR1_Bananas-$ECD002)
	RTL
+	CMP.w #$00CA : BNE.b +
	LDA.w #((Pacifica_RipcurlBR2_Bananas_End-Pacifica_RipcurlBR2_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_RipcurlBR2_Bananas-$ECD002)
	RTL
+	CMP.w #$0080 : BNE.b +
	LDA.w #((Pacifica_SurfsUpMain_Bananas_End-Pacifica_SurfsUpMain_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_SurfsUpMain_Bananas-$ECD002)
	RTL
+	CMP.w #$00E0 : BNE.b +
	LDA.w #((Pacifica_SurfsUpBR1_Bananas_End-Pacifica_SurfsUpBR1_Bananas)>>2)
	STA.b $1C
	LDX.w #(Pacifica_SurfsUpBR1_Bananas-$ECD002)
	RTL
+	CMP.w #$00E2 : BEQ.b .ban_empty
	CMP.w #$0134 : BEQ.b .ban_empty
	CMP.w #$00D0 : BEQ.b .ban_empty
	CMP.w #$00D2 : BNE.b +
.ban_empty:
	STZ.b $1C
	LDX.w #$0000
	RTL
+
.vanilla:
	LDA.l $ECD004,x
	SEC
	SBC.l $ECD002,x
	LSR
	LSR
	STA.b $1C
	LDA.l $ECD002,x
	TAX
	RTL

; Hook 2am ($B7D516): Full-room free-scroll camera bounds for Dingy, Stormy, Sunken ($31/$97/$98).
; Entry: DB=$FD, M=0, X=0, X=vanilla box start, $1E=vanilla box end.
; Sets Box 0 ($7E9A5A/$7E9C5A) to exact room pixel dimensions and returns A=$1E, X=0
; so CODE_B7D4B1 skips vanilla camera boxes and lets the camera follow Kongs freely!
Pacifica_CameraBoundsHook:
	LDA.l $0005E5
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b + : JMP.w .vanilla : +
	LDA.l $0000C0
	AND.w #$00FF
	CMP.w #$003F : BNE.b + : JMP.w .dingy_main   : +
	CMP.w #$0094 : BNE.b + : JMP.w .dingy_br1    : +
	CMP.w #$0095 : BNE.b + : JMP.w .dingy_br2    : +
	CMP.w #$0026 : BNE.b + : JMP.w .stormy_main  : +
	CMP.w #$0068 : BNE.b + : JMP.w .stormy_br1   : +
	CMP.w #$0069 : BNE.b + : JMP.w .stormy_br2   : +
	CMP.w #$0031 : BNE.b + : JMP.w .sunken_main  : +
	CMP.w #$0097 : BNE.b + : JMP.w .sunken_br1   : +
	CMP.w #$0098 : BNE.b + : JMP.w .sunken_br2   : +
	CMP.w #$004A : BNE.b + : JMP.w .cliff_main   : +
	CMP.w #$0099 : BNE.b + : JMP.w .cliff_br1    : +
	CMP.w #$009A : BNE.b + : JMP.w .cliff_br2    : +
	CMP.w #$0035 : BNE.b + : JMP.w .ripcurl_main : +
	CMP.w #$0064 : BNE.b + : JMP.w .ripcurl_br1  : +
	CMP.w #$0065 : BNE.b + : JMP.w .ripcurl_br2  : +
	CMP.w #$0040 : BNE.b + : JMP.w .surfsup_main : +
	CMP.w #$0070 : BNE.b + : JMP.w .surfsup_br1  : +
	CMP.w #$0071 : BNE.b + : JMP.w .surfsup_br2  : +
.vanilla:
	TXA
	LDX.w #$0000
	RTL
.dingy_main:
	LDA.w #$0B80                   ; 84*32 + $0100 = 2944 px
	STA.l $7E9A5A
	LDA.w #$0CA0                   ; 93*32 + $0100 = 3232 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.dingy_br1:
	LDA.w #$02A0                   ; 13*32 + $0100 = 672 px
	STA.l $7E9A5A
	LDA.w #$04C0                   ; 30*32 + $0100 = 1216 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.dingy_br2:
	LDA.w #$0320                   ; 17*32 + $0100 = 800 px
	STA.l $7E9A5A
	LDA.w #$02C0                   ; 14*32 + $0100 = 704 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.stormy_main:
	LDA.w #$0170                   ; Pier floor $1973 >= $0170 prevents CODE_B3AB52 HDMA underflow
	STA.l $7E9B5A
	LDA.w #$29A0                   ; 325*32 + $0100 = 10656 px
	STA.l $7E9A5A
	LDA.w #$02FF                   ; 16*32 + $0100 - 1 (matches vanilla Mode 0 DATA_B7D73E[0])
	STA.l $7E9C5A
	JMP.w .skip_boxes
.stormy_br1:
	LDA.w #$0170                   ; Pier floor $1973 >= $0170
	STA.l $7E9B5A
	LDA.w #$0400                   ; 24*32 + $0100 = 1024 px
	STA.l $7E9A5A
	LDA.w #$02FF
	STA.l $7E9C5A
	JMP.w .skip_boxes
.stormy_br2:
	LDA.w #$0170                   ; Pier floor $1973 >= $0170
	STA.l $7E9B5A
	LDA.w #$0420                   ; 25*32 + $0100 = 1056 px
	STA.l $7E9A5A
	LDA.w #$02FF
	STA.l $7E9C5A
	JMP.w .skip_boxes
.sunken_main:
	LDA.w #$0680                   ; 44*32 + $0100 = 1664 px
	STA.l $7E9A5A
	LDA.w #$0AC0                   ; 78*32 + $0100 = 2752 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.sunken_br1:
	LDA.w #$02C0                   ; 14*32 + $0100 = 704 px
	STA.l $7E9A5A
	LDA.w #$0300                   ; 16*32 + $0100 = 768 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.sunken_br2:
	LDA.w #$02A0                   ; 13*32 + $0100 = 672 px
	STA.l $7E9A5A
	LDA.w #$0440                   ; 26*32 + $0100 = 1088 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.cliff_main:
	LDA.w #$0400                   ; 24*32 + $0100 = 1024 px
	STA.l $7E9A5A
	LDA.w #$2000                   ; 248*32 + $0100 = 8192 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.cliff_br1:
	LDA.w #$0280                   ; 12*32 + $0100 = 640 px
	STA.l $7E9A5A
	LDA.w #$0340                   ; 18*32 + $0100 = 832 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.cliff_br2:
	LDA.w #$0480                   ; 28*32 + $0100 = 1152 px
	STA.l $7E9A5A
	LDA.w #$01E0                   ; 7*32 + $0100 = 480 px
	STA.l $7E9C5A
	JMP.w .skip_boxes
.ripcurl_main:
	LDA.w #$0A00                   ; 72*32 + $0100 = 2560 px
	STA.l $7E9A5A
	LDA.w #$08A0                   ; 61*32 + $0100 = 2208 px
	STA.l $7E9C5A
	BRA.b .skip_boxes
.ripcurl_br1:
	LDA.w #$0300                   ; 16*32 + $0100 = 768 px
	STA.l $7E9A5A
	LDA.w #$03E0                   ; 23*32 + $0100 = 992 px
	STA.l $7E9C5A
	BRA.b .skip_boxes
.ripcurl_br2:
	LDA.w #$0420                   ; 25*32 + $0100 = 1056 px
	STA.l $7E9A5A
	LDA.w #$02E0                   ; 15*32 + $0100 = 736 px
	STA.l $7E9C5A
	BRA.b .skip_boxes
.surfsup_main:
	LDA.w #$3A40                   ; 458*32 + $0100 = 14912 px
	STA.l $7E9A5A
	LDA.w #$02FF                   ; 16*32 + $0100 - 1 (Mode 8 height 16)
	STA.l $7E9C5A
	BRA.b .skip_boxes
.surfsup_br1:
	LDA.w #$0360                   ; 19*32 + $0100 = 864 px
	STA.l $7E9A5A
	LDA.w #$0500                   ; 32*32 + $0100 = 1280 px
	STA.l $7E9C5A
	BRA.b .skip_boxes
.surfsup_br2:
	LDA.w #$0800                   ; 56*32 + $0100 = 2048 px
	STA.l $7E9A5A
	LDA.w #$02FF                   ; 16*32 + $0100 - 1
	STA.l $7E9C5A
.skip_boxes:
	LDA.b $1E                      ; A == $1E => skips vanilla camera boxes (uses Box 0 = full room)
	LDX.w #$0000
	RTL

; Hook 2ao ($BB8DF8 & $BB9651): Swap Lurchin ($0065) in Ripcurl Reef & LargePipe ($0020) in Dingy Drain-Pipe
; Entry: M=0, X=0, X=pal_id*2. Preserves X and Y. Returns A=16-bit Bank $FD offset.
Pacifica_SpritePalHook:
	CPX.w #$00CA                         ; Palette $0065 (Lurchin) * 2
	BEQ.b .chk_lurchin
	CPX.w #$0040                         ; Palette $0020 (LargePipe) * 2
	BNE.b .vanilla
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$003F                         ; Dingy Drain-Pipe Main
	BEQ.b .dingy_pipe
	CMP.w #$0094                         ; Dingy Drain-Pipe BR1
	BEQ.b .dingy_pipe
	CMP.w #$0095                         ; Dingy Drain-Pipe BR2
	BNE.b .vanilla
.dingy_pipe:
	LDA.w #(Pacifica_DingyLargePipePal&$FFFF)
	RTL
.chk_lurchin:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0035                         ; Ripcurl Reef Main
	BEQ.b .ripcurl_lurchin
	CMP.w #$0064                         ; Ripcurl Reef BR1
	BNE.b .vanilla
.ripcurl_lurchin:
	LDA.w #(Pacifica_RipcurlLurchinPal&$FFFF)
	RTL
.vanilla:
	LDA.l $FD3201,x
	RTL

; Hook 2ap ($B2B6F2): Despawn Toboggan/Hook/Backwall cleanly ONLY AFTER dismounted into exit barrel
Pacifica_TobogganDespawnHook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0040
	BNE.b .vanilla
	LDX.b $70
	LDA.l $7E005E,x
	ORA.l $7E0060,x
	BNE.b .vanilla                       ; NEVER despawn while either Kong is mounted (CODE_B2BB62 clobbers X!)
	LDA.l $7E0046,x
	BIT.w #$0002                         ; Only despawn AFTER Kong actually dismounted into barrel (CODE_B889D2)
	BEQ.b .vanilla
	LDA.l $7E0012,x
	CMP.w #$2780                         ; Exit barrel [77] zone ($2849)
	BCC.b .vanilla
	JSL.l $BB9482                        ; Delete Toboggan sprite (caller deletes Hook & Backwall)
	SEC
	RTL
.vanilla:
	JML.l $BBAB52

; Hook 2aq post ($B3CADC -> Post): keep BR1 Surf's Up ($70) normal controls (no $0200 poison-reverse)
Pacifica_DrainPipeWaterPost:
	JSL.l $BB85BB                        ; Vanilla bubbles
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla_post
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0070
	BEQ.b .done
.vanilla_post:
	LDA.w $05AF
	BIT.w #$0010
	BEQ.b .done
	ORA.w #$0200
	STA.w $05AF
.done:
	RTL

; Hook 2ar ($B3C39C): Set $050F=$8000 before sprite/Toboggan physics in Surf's Up ($40)
Pacifica_SurfsUpPrePhysicsHook:
	JSL.l $BB8582
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .done
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0040
	BNE.b .done
	LDA.w #$8000
	STA.l $7E050F
.done:
	RTL

; Hook 2as ($B3C3AC): Restore Surf's Up ($40) low water ($0274) for visual HDMA + splashes + bubbles after physics
Pacifica_SurfsUpPostPhysicsHook:
	JSL.l $B78000                        ; Original replaced call
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b +
	RTL
+
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0040
	BEQ.b +
	RTL
+
	PHB
	PEA.w $0000
	PLB
	PLB                                  ; DB = $00 (mirrors $7E0000..$7E1FFF)
	LDA.w #$0210
	TRB.w $05AF                          ; Never swim or reverse controls in Surf's Up Main
	; Populate 16-entry water HDMA scroll table $7EA51A..$7EA558 (CODE_B3E130 ch 3/4)
	LDA.w $1973
	CLC
	ADC.w #$000C
	TAY                                  ; Y = water V-scroll ($1973 + $0C)
	LDX.w #$0000
.hdma_loop:
	TYA
	STA.l $7EA51C,x
	TXA
	LSR
	LSR
	CLC
	ADC.b $00
	LSR
	AND.w #$0003
	SEC
	SBC.w #$0001
	STA.b $1A
	LDA.w $196D
	LSR
	CLC
	ADC.b $1A
	STA.l $7EA51A,x
	INX
	INX
	INX
	INX
	CPX.w #$0040
	BNE.b .hdma_loop
	LDX.w $04F9
	BEQ.b .done_pop
	LDA.b $12,x
	CMP.w #$2870                         ; Walking zone past exit barrel [76]
	BCC.b .in_ski_zone
	LDA.w #$0340                         ; Hide water cleanly below Mode 8 bottom ($02FF)
	STA.w $050F
	STA.w $0513
	STZ.w $0517
	BRA.b .done_pop
.in_ski_zone:
	LDA.w #$0274
	STA.w $050F
	STA.w $0513
	LDA.b $16,x                          ; Active Kong Y
	BMI.b .bubbles
	CMP.w $050F
	BCC.b .above
	LDA.w $0517
	BNE.b .bubbles
	LDA.w #$0001
	STA.w $0517
	BRA.b .do_splash
.above:
	LDA.w $0517
	BEQ.b .bubbles
	STZ.w $0517
.do_splash:
	LDX.w $04F9
	STX.b $70
	LDY.w #$0026                         ; LargeWaterSplash (16-frame splash, never reads $050F=$8000!)
	JSL.l !ADDR_CODE_BB8585
	BCS.b .splash_sfx
	LDX.b $76                            ; Newly spawned splash slot
	STZ.b $5A,x                          ; Stationary movement mode (CODE_B9E0E8 = RTS)
	LDA.w #$0274                         ; Pin splash cleanly to water surface Y=$0274
	STA.b $16,x
	LDA.b $1E,x
	ORA.w #$3000                         ; OAM priority 3 (visible in front of water & pipes)
	STA.b $1E,x
.splash_sfx:
	LDA.w #$0766                         ; Water splash SFX
	JSL.l $B28018
.bubbles:
	JSL.l $BB85BB                        ; Update & render rising underwater bubbles
.done_pop:
	PLB
	RTL

warnpc $FE9400

org $FE9406
Pacifica_SunkenMain_Sprites:
	incbin "../assets/sunken_spruce/SunkenMain_Sprites.bin"
Pacifica_SunkenBR1_Sprites:
	incbin "../assets/sunken_spruce/SunkenBR1_Sprites.bin"
Pacifica_SunkenBR2_Sprites:
	incbin "../assets/sunken_spruce/SunkenBR2_Sprites.bin"
Pacifica_CliffMain_Sprites:
	incbin "../assets/cliffside_blast/CliffsideMain_Sprites.bin"
Pacifica_CliffBR1_Sprites:
	incbin "../assets/cliffside_blast/CliffsideBR1_Sprites.bin"
Pacifica_CliffBR2_Sprites:
	incbin "../assets/cliffside_blast/CliffsideBR2_Sprites.bin"
Pacifica_RipcurlMain_Sprites:
	incbin "../assets/ripcurl_reef/RipcurlMain_Sprites.bin"
Pacifica_RipcurlBR1_Sprites:
	incbin "../assets/ripcurl_reef/RipcurlBR1_Sprites.bin"
Pacifica_RipcurlBR2_Sprites:
	incbin "../assets/ripcurl_reef/RipcurlBR2_Sprites.bin"
Pacifica_SurfsUpMain_Sprites:
	incbin "../assets/surfs_up/SurfsUpMain_Sprites.bin"
Pacifica_SurfsUpBR1_Sprites:
	incbin "../assets/surfs_up/SurfsUpBR1_Sprites.bin"
Pacifica_SurfsUpBR2_Sprites:
	incbin "../assets/surfs_up/SurfsUpBR2_Sprites.bin"

; Extended Bank $FE routines in spr1 tail ($FE9406..$FEB800)
Pacifica_LookupSpriteScript_Ext:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b + : JMP.w .vanilla_fast : +
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0040
	BNE.b + : JMP.w .surfsup      : +
	CMP.w #$0070
	BNE.b + : JMP.w .surfsup      : +
	CMP.w #$0071
	BNE.b + : JMP.w .surfsup      : +
	CMP.w #$0035
	BNE.b + : JMP.w .ripcurl_main : +
	CMP.w #$004A
	BNE.b + : JMP.w .cliff_main   : +
	CMP.w #$003F
	BNE.b + : JMP.w .dingy_main   : +
	CMP.w #$0031
	BNE.b + : JMP.w .sunken_main  : +
	CMP.w #$0095
	BEQ.b .dingy_br2
	CMP.w #$0098
	BEQ.b .sunken_br2
	CMP.w #$0026
	BEQ.b .stormy_main
	CMP.w #$0068
	BNE.b .vanilla_fast
	; Stormy Seas BR1 ($68): remap Green Banana controller ($0A5E) & Klasp ($09AC)
	CPX.w #$0A5E : BNE.b + : LDA.w #(Pacifica_SSS_StormyBR1_GreenBan&$FFFF) : RTL : +
	CPX.w #$09AC : BNE.b .vanilla_fast : LDA.w #(Pacifica_SSS_StormyBR1_Klasp&$FFFF) : RTL
.stormy_main:
	; Stormy Seas Main ($26): remap BazzaSpawner ($0670), RecoveryCannon ($09A8), Klasp ($09AA)
	CPX.w #$0670 : BNE.b + : LDA.w #(Pacifica_SSS_StormyBazza&$FFFF) : RTL : +
	CPX.w #$09A8 : BNE.b + : LDA.w #(Pacifica_SSS_StormyEndCannon&$FFFF) : RTL : +
	CPX.w #$09AA : BNE.b .vanilla_fast : LDA.w #(Pacifica_SSS_StormyMain_Klasp&$FFFF) : RTL
.dingy_br2:
	; Dingy Drain-Pipe BR2 ($95): remap Manual Cannon ($0182) -> 360-deg continuous spinner
	CPX.w #$0182
	BNE.b .vanilla_fast
	LDA.w #(Pacifica_SSS_DingyBR2_SpinCannon&$FFFF)
	RTL
.sunken_br2:
	; Sunken Spruce BR2 ($98): remap 5x BazzaSpawner sentinels $090A..$090E
	CPX.w #$090A : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_BR2_RA&$FFFF) : RTL : +
	CPX.w #$090C : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_BR2_L2&$FFFF) : RTL : +
	CPX.w #$090E : BNE.b .vanilla_fast : LDA.w #(Pacifica_SSS_SunkenBazza_BR2_RB&$FFFF) : RTL
.vanilla_fast:
	LDA.l $FF0040,x
	RTL
.dingy_main:
	CPX.w #$07C8 : BNE.b + : LDA.w #(Pacifica_SSS_DingySolidPipe&$FFFF)   : RTL : +
	CPX.w #$01A2 : BNE.b + : LDA.w #(Pacifica_SSS_DingyKoinCannon&$FFFF)  : RTL : +
	CPX.w #$09A0 : BNE.b + : LDA.w #(Pacifica_SSS_DingyLurchin_38D&$FFFF) : RTL : +
	CPX.w #$09A2 : BNE.b + : LDA.w #(Pacifica_SSS_DingyLurchin_38U&$FFFF) : RTL : +
	CPX.w #$09A4 : BNE.b + : LDA.w #(Pacifica_SSS_DingyLurchin_28D&$FFFF) : RTL : +
	CPX.w #$09A6 : BNE.b .vanilla_tail : LDA.w #(Pacifica_SSS_DingyLurchin_28U&$FFFF) : RTL
.sunken_main:
	; Sunken Spruce Main ($31): remap 5x BazzaSpawner ($0900..$0908) + 6x Koco/BountyBass ($0910..$091A) + 2x 28px Lurchin ($091C..$091E)
	CPX.w #$0900 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_L66&$FFFF)   : RTL : +
	CPX.w #$0902 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_L69&$FFFF)   : RTL : +
	CPX.w #$0904 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_R53&$FFFF)   : RTL : +
	CPX.w #$0906 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_R60&$FFFF)   : RTL : +
	CPX.w #$0908 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBazza_R62&$FFFF)   : RTL : +
	CPX.w #$0910 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenKoco_R&$FFFF)       : RTL : +
	CPX.w #$0912 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenKoco_L&$FFFF)       : RTL : +
	CPX.w #$0914 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBBass_Coin&$FFFF)   : RTL : +
	CPX.w #$0916 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenBBass_Item&$FFFF)   : RTL : +
	CPX.w #$0918 : BNE.b + : LDA.w #(Pacifica_SSS_SunkenKoco_PairL&$FFFF)   : RTL : +
	CPX.w #$091A : BNE.b + : LDA.w #(Pacifica_SSS_SunkenKoco_PairR&$FFFF)   : RTL : +
	CPX.w #$091C : BNE.b + : LDA.w #(Pacifica_SSS_DingyLurchin_28D&$FFFF)   : RTL : +
	CPX.w #$091E : BNE.b .vanilla_tail : LDA.w #(Pacifica_SSS_DingyLurchin_28U&$FFFF) : RTL
.vanilla_tail:
	LDA.l $FF0040,x
	RTL
.cliff_main:
	CPX.w #$0910
	BCC.b .vanilla_tail
	CPX.w #($0910+(Pacifica_CliffCannon_Ptrs_End-Pacifica_CliffCannon_Ptrs))
	BCS.b .vanilla_tail
	LDA.l Pacifica_CliffCannon_Ptrs-$0910,x
	RTL
.ripcurl_main:
	CPX.w #$0970
	BCC.b .vanilla_tail
	CPX.w #($0970+(Pacifica_Ripcurl_Ptrs_End-Pacifica_Ripcurl_Ptrs))
	BCS.b .vanilla_tail
	LDA.l Pacifica_Ripcurl_Ptrs-$0970,x
	RTL
.surfsup:
	CPX.w #$0990
	BCC.b .vanilla_tail
	CPX.w #($0990+(Pacifica_SurfsUp_Ptrs_End-Pacifica_SurfsUp_Ptrs))
	BCS.b .vanilla_tail
	LDA.l Pacifica_SurfsUp_Ptrs-$0990,x
	RTL

; Hook 2aw ($B9B97C): Bonus Coin already-collected check using Pacifica progress slots
Pacifica_GetLevelProgressX_And:
	PHA
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E05B9
	AND.w #$00FF
	JSR.w Pacifica_MapLevelToSlot
	TAX
	PLA
	AND.l $7E0632,x
	RTL
.vanilla:
	LDA.l $7E05B9
	TAX
	PLA
	AND.l $7E0632,x
	RTL

; Hook 2ax ($808EA8, $808EBE, $BBD142): Isolate 32-byte RNG shuffle buffer in $7E1CE0..$7E1CFF for World 9
; (protects !PAC_RAM $06B0..$06BF and Camera Box table $7E995A..$7EA159!)
Pacifica_RNGInit_Hook:
	LDA.l $7E06CF
	STA.l $7E06AD
	TAX
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .pac
	SEP.b #$20
.loop_van:
	TXA
	STA.l $7E06AF,x
	DEX
	BPL.b .loop_van
	REP.b #$20
	RTL
.pac:
	SEP.b #$20
.loop_pac:
	TXA
	STA.l $7E1CE0,x
	DEX
	BPL.b .loop_pac
	REP.b #$20
	RTL

Pacifica_RNGNext_Hook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .pac_retry
.van_retry:
	JSL.l $808C60
	AND.l $7E06CF
	TAX
	LDA.l $7E06AF,x
	BIT.w #$0080
	BNE.b .van_retry
	ORA.w #$0080
	STA.l $7E06AF,x
	AND.w #$007F
	TAY
	LDA.l $7E06AD
	DEC
	STA.l $7E06AD
	BPL.b .van_ok
	JSL.l Pacifica_RNGInit_Hook
	TYA
	SEC
	RTL
.van_ok:
	CLC
	TYA
	RTL
.pac_retry:
	JSL.l $808C60
	AND.l $7E06CF
	TAX
	LDA.l $7E1CE0,x
	BIT.w #$0080
	BNE.b .pac_retry
	ORA.w #$0080
	STA.l $7E1CE0,x
	AND.w #$007F
	TAY
	LDA.l $7E06AD
	DEC
	STA.l $7E06AD
	BPL.b .pac_ok
	JSL.l Pacifica_RNGInit_Hook
	TYA
	SEC
	RTL
.pac_ok:
	CLC
	TYA
	RTL

Pacifica_GreenBanMiss_Hook:
	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BEQ.b .pac
	LDA.l $7E06AF,x
	EOR.w #$0080
	STA.l $7E06AF,x
	RTL
.pac:
	LDA.l $7E1CE0,x
	EOR.w #$0080
	STA.l $7E1CE0,x
	RTL

; Hook 2ay ($B3A6F7): Breakable cracked pier plank ($15E6=1 -> col=99, row=7) for Stormy Seas ($26)
Pacifica_StormyPlankHook:
	LDA.l $7E15E6
	BNE.b +
	JML.l $B3A75E
+	LDA.l $7E05E5
	AND.w #$00FF
	CMP.w #!PACIFICA_WORLD_ID
	BNE.b .vanilla
	LDA.l $7E00C0
	AND.w #$00FF
	CMP.w #$0026
	BEQ.b .stormy
.vanilla:
	LDA.l $7E15E6
	JML.l $B3A6FC
.stormy:
	LDA.w #$0020                   ; repl_mt=$01 -> $0100 >> 3 = $0020
	CLC
	ADC.l $7E1967
	STA.b $1A
	LDA.b $8E
	STA.b $1C
	LDA.w #$0008
	STA.b $1D
	LDY.w #$0003                   ; 3 rows of 8x8 tiles (top 24 px of metatile)
	LDA.w #$7F8C                   ; VRAM word addr for Stormy Seas col=99, row=7
.vram_loop:
	STA.b $20
	JSL.l $B78012
	BCC.b +
	JML.l $B3A75E
+	LDA.b $1A
	CLC
	ADC.w #$0008
	STA.b $1A
	LDA.b $20
	CLC
	ADC.w #$0020
	DEY
	BNE.b .vram_loop
	LDA.w #$0000
	STA.l $7E15E6                  ; Clear $15E6 once DMA queue accepted all 3 rows
	LDA.w #$0C6E                   ; Tilemap RAM offset (99*16 + 7)*2 = $0C6E
	CLC
	ADC.b $8C
	STA.b $1A
	LDA.b $8E
	STA.b $1C
	LDA.w #$0001                   ; Broken pier plank metatile $0001
	STA.b [$1A]
	JML.l $B3A75E

warnpc $FEB800

; ============================================================================
; 8b. BANK $FE DINGY & STORMY SPRITE DATA (GarbageData $FEB800..$FEBFFF - 2,048 B freespace!)
; ============================================================================
org $FEB800

Pacifica_DingyMain_Sprites:
	incbin "../assets/dingy_drainpipe/DingyMain_Sprites.bin"
Pacifica_DingyBR1_Sprites:
	incbin "../assets/dingy_drainpipe/DingyBR1_Sprites.bin"
Pacifica_DingyBR2_Sprites:
	incbin "../assets/dingy_drainpipe/DingyBR2_Sprites.bin"
Pacifica_StormyMain_Sprites:
	incbin "../assets/stormy_seas/StormyMain_Sprites.bin"
Pacifica_StormyBR1_Sprites:
	incbin "../assets/stormy_seas/StormyBR1_Sprites.bin"
Pacifica_StormyBR2_Sprites:
	incbin "../assets/stormy_seas/StormyBR2_Sprites.bin"

warnpc $FEBFFF

; ============================================================================
; 7. BANK $FF CUSTOM SSS SCRIPTS (Verified GarbageData $FFF2FC..$FFFBFF)
; ============================================================================
org $FFF300
; Stormy Seas Main ($26) BazzaSpawner swimming left ($231C -> $21C0)
Pacifica_SSS_StormyBazza:
	db $F9,$AA,$92,$64,$C0,$21,$66,$C0,$FE,$EF
; Stormy Seas BR1 ($68) 15 Green Bananas coordinates (+64y padded) & SSS controller script
Pacifica_StormyBR1_GreenBananas:
	dw $0229,$01D5, $0229,$0215, $0269,$01D5, $0269,$0215
	dw $02A9,$01D5, $02A9,$0215, $02E9,$01D5, $02E9,$0215
	dw $0229,$01D5, $0229,$0215, $0269,$01D5, $0269,$0215
	dw $02A9,$01D5, $02A9,$0215, $02E9,$01D5
Pacifica_SSS_StormyBR1_GreenBan:
	db $F9,$90,$B5,$5C : dw Pacifica_StormyBR1_GreenBananas : db $5E,$0F,$00,$EF
; Sunken Spruce Main ($31) & BR2 ($98) custom BazzaSpawners (DATA_FF92AA base)
Pacifica_SSS_SunkenBazza_L66:
	db $F9,$AA,$92,$64,$E8,$01,$66,$C0,$01,$EF
Pacifica_SSS_SunkenBazza_L69:
	db $F9,$AA,$92,$64,$70,$02,$66,$C0,$01,$62,$30,$00,$EF
Pacifica_SSS_SunkenBazza_R53:
	db $F9,$AA,$92,$64,$A0,$03,$66,$40,$FE,$EF
Pacifica_SSS_SunkenBazza_R60:
	db $F9,$AA,$92,$64,$70,$06,$66,$C0,$01,$EF
Pacifica_SSS_SunkenBazza_R62:
	db $F9,$AA,$92,$64,$70,$06,$66,$C0,$01,$62,$30,$00,$EF
Pacifica_SSS_SunkenBazza_BR2_RA:
	db $F9,$AA,$92,$64,$70,$02,$66,$C0,$01,$EF
Pacifica_SSS_SunkenBazza_BR2_L2:
	db $F9,$AA,$92,$64,$00,$01,$66,$40,$FE,$62,$20,$00,$EF
Pacifica_SSS_SunkenBazza_BR2_RB:
	db $F9,$AA,$92,$64,$70,$02,$66,$C0,$01,$62,$38,$00,$EF
incsrc "../assets/cliffside_blast/Cliffside_SSS.inc"
incsrc "../assets/ripcurl_reef/Ripcurl_SSS.inc"
incsrc "../assets/surfs_up/SurfsUp_SSS.inc"
; Dingy Drain-Pipe ($3F): solid standable LargePipe ($027C MillPlatform + Pose $0032 LargePipe + Pal $0020, $5A=0 static)
Pacifica_SSS_DingySolidPipe:
	db $FF,$7C,$02,$06,$CE,$1B,$F3,$32,$00,$FE,$00,$20,$FC,$20,$00,$0E,$D0,$00,$3A,$00,$00,$2A,$00,$00,$2E,$00,$00,$5A,$00,$00,$38,$00,$00,$EF
; Dingy Drain-Pipe ($3F): tuned Koin Auto-Fire UP Barrel Cannon (power=$80, flight=$16 frames -> steer right onto Koin platform)
Pacifica_SSS_DingyKoinCannon:
	db $F4,$D7,$65,$0C,$00,$00,$00,$00,$00,$80,$16,$00,$5A,$04,$00,$58,$00,$F6,$EF
; Dingy Drain-Pipe ($3F): custom vertical patrol Lurchins (38px & 28px amplitude, zero wall clips)
Pacifica_SSS_DingyLurchin_38D:
	db $F9,$C2,$75,$2E,$00,$02,$5C,$26,$26,$EF
Pacifica_SSS_DingyLurchin_38U:
	db $F9,$C2,$75,$2E,$00,$FE,$5C,$26,$26,$EF
Pacifica_SSS_DingyLurchin_28D:
	db $F9,$C2,$75,$2E,$00,$02,$5C,$1C,$1C,$EF
Pacifica_SSS_DingyLurchin_28U:
	db $F9,$C2,$75,$2E,$00,$FE,$5C,$1C,$1C,$EF
; Dingy Drain-Pipe BR2 ($95) 360-degree continuous spinning manual barrel cannon
Pacifica_SSS_DingyBR2_SpinCannon:
	db $F4,$C1,$65,$08,$00,$30,$00,$00,$00,$90,$24,$00,$5A,$04,$00,$EF
; Stormy Seas Main ($26) Auto-Fire UP-LEFT recovery barrel cannon at end ropes (angle=$E0, speed=$80, flight=$14)
Pacifica_SSS_StormyEndCannon:
	db $F4,$D7,$65,$08,$E0,$40,$00,$00,$00,$80,$14,$00,$5A,$01,$00,$EF
; Stormy Seas Main ($26) & BR1 ($68) Klasp patrols clamped strictly inside rope spans
Pacifica_SSS_StormyMain_Klasp:
	db $F9,$FC,$80,$64,$88,$B0,$30,$80,$FD,$FE,$00,$60,$EF
Pacifica_SSS_StormyBR1_Klasp:
	db $F9,$FC,$80,$64,$3B,$C5,$30,$80,$FD,$FE,$00,$60,$EF
; Sunken Spruce Main ($31) trunk-isolated Koco ($73B1 base) & BountyBass ($94C4 base) wide patrols (84px inside 128px trunks)
Pacifica_SSS_SunkenKoco_R:
	db $F9,$B1,$73,$30,$E0,$00,$60,$2A,$2A,$EF
Pacifica_SSS_SunkenKoco_L:
	db $F9,$B1,$73,$30,$20,$FF,$60,$2A,$2A,$FE,$00,$60,$EF
Pacifica_SSS_SunkenKoco_PairL:
	db $F9,$B1,$73,$30,$E0,$00,$60,$42,$12,$EF
Pacifica_SSS_SunkenKoco_PairR:
	db $F9,$B1,$73,$30,$20,$FF,$60,$12,$42,$FE,$00,$60,$EF
Pacifica_SSS_SunkenBBass_Coin:
	db $F9,$C4,$94,$60,$2A,$2A,$30,$80,$FE,$6C,$04,$00,$EF
Pacifica_SSS_SunkenBBass_Item:
	db $F9,$C4,$94,$60,$2A,$2A,$30,$80,$01,$6C,$11,$00,$EF

; Progression Rebalance & Kaos Kore Gate Helpers (inside GarbageData $FFF2FC..$FFFBFF)
Pacifica_BoomerText_B496E6:
	JSR.w Pacifica_PatchBoomerText
	LDA.w $05CB
	CMP.w #$0062
	RTL

Pacifica_BoomerText_B49709:
	JSR.w Pacifica_PatchBoomerText
	LDA.w $1C9B
	CMP.w #$0500
	RTL

; Idempotently patch Boomer's decompressed dialogue ($7EA9DE):
;   String03 ("15" -> "18") and String04 ("25" -> "26")
Pacifica_PatchBoomerText:
	PHP
	REP.b #$30
	PHA
	PHX
	PHY
	LDA.l $7EA7BA+$06          ; String03 offset
	TAX
	LDY.w #$0040
.scan15:
	LDA.l $7EA9DE,x
	CMP.w #$3531               ; '1','5'
	BEQ.b .hit15
	INX
	DEY
	BNE.b .scan15
	BRA.b .chk25
.hit15:
	SEP.b #$20
	LDA.b #$38                 ; '8' -> "18"
	STA.l $7EA9DE+1,x
	REP.b #$20
.chk25:
	LDA.l $7EA7BA+$08          ; String04 offset
	TAX
	LDY.w #$0080
.scan25:
	LDA.l $7EA9DE,x
	CMP.w #$3532               ; '2','5'
	BEQ.b .hit25
	INX
	DEY
	BNE.b .scan25
	BRA.b .done
.hit25:
	SEP.b #$20
	LDA.b #$36                 ; '6' -> "26"
	STA.l $7EA9DE+1,x
	REP.b #$20
.done:
	PLY
	PLX
	PLA
	PLP
	RTS

; Hook $B4CB49: Trigger Kaos Kore cliff explosion when Razor Ridge & Pacifica bosses are beaten
; and the player drives the Turbo Ski ($05EB >= 2) into the front water bay ($0258..$02B8, $0178..$01B8).
Pacifica_MainMapKaosKoreGate:
	JSL.l $B7B009
	LDA.w $05FD
	BIT.w #$0800               ; Cliff already exploded?
	BNE.b .done
	LDA.w $1D39                ; Explosion countdown active?
	BNE.b .done
	LDA.w $0694
	BIT.w #$0002               ; Razor Ridge boss defeated?
	BEQ.b .done
	LDA.w !PAC_BOSS_BARBOS
	BIT.w #$0002               ; Pacifica Barbos's Barrier defeated?
	BEQ.b .done
	LDA.w $05EB
	CMP.w #$0002               ; Turbo Ski (2) or Gyrocopter (3)?
	BCC.b .done
	LDY.w $04F9
	LDA.w $0038,y              ; Actively riding vehicle?
	CMP.w #$0009
	BNE.b .done
	LDX.w $1C3D                ; Vehicle sprite DP slot
	LDA.b $12,x                ; X in [$0258, $02B8)
	CMP.w #$0258
	BCC.b .done
	CMP.w #$02B8
	BCS.b .done
	LDA.b $16,x                ; Y in [$0178, $01B8)
	CMP.w #$0178
	BCC.b .done
	CMP.w #$01B8
	BCS.b .done
	; Trigger vanilla cliff explosion animation + clear cliff wall collision
	LDA.w #$0800
	TSB.w $05FD
	LDA.w #$0010
	STA.w $1D39
	LDA.w #$0000
	STA.l $7E86D7
	STA.l $7E86D9
	STA.l $7E86DA
	INC.b $C0
.done:
	RTL
warnpc $FFFBFF
