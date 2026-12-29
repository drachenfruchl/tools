untyped

global function CChain_Init

global function CChain_Create
global function CChain_StartEffect
global function CChain_RegisterEffect
global function CChain_SetString
global function CChain_SetPos
global function CChain_SetFontSize
global function CChain_Clear

global struct SegmentData {
    var 	rui 		= null
    float 	msgAlpha 	= 1.0
    float 	msgFontSize = 25.0
    float 	thicken 	= 0.0
    vector	msgPos 		= < 0.0, 0.0, 0.0 >//< 0.825, 0.95, 0.0 >
    vector	msgColor 	= < 1.0, 1.0, 1.0 >
    string	msgText 	= ""
	int 	index 		= 0
	float 	phaseOffset = 0.0
}

global typedef CCEffect void functionref( SegmentData, array<var> = 0 )

global struct CharChain {
	array<SegmentData> segments = []
	table< string, array<var> > prevEffects
	vector anchor = < 0.79, 0.94, 0.0 >
}

table< string, CCEffect > CChain_Effects

void function CChain_Init(){
	CChain_Effects[ "WAVE_VERTICAL"   ] <- WAVE_VERTICAL
	CChain_Effects[ "WAVE_HORIZONTAL" ] <- WAVE_HORIZONTAL
	CChain_Effects[ "WAVE_COMBINED"   ] <- WAVE_COMBINED
	CChain_Effects[ "ALPHA_FADE" 	  ] <- ALPHA_FADE
	CChain_Effects[ "RGB" 			  ] <- RGB
	CChain_Effects[ "PULSE" 		  ] <- PULSE
	CChain_Effects[ "BOUNCE" 		  ] <- BOUNCE
	CChain_Effects[ "SHAKE" 		  ] <- SHAKE
	CChain_Effects[ "FLICKER"		  ] <- FLICKER
	CChain_Effects[ "TYPEWRITER" 	  ] <- TYPEWRITER
	CChain_Effects[ "GLITCH" 		  ] <- GLITCH
	CChain_Effects[ "SHINE" 		  ] <- SHINE
}

void function CChain_RegisterEffect( CCEffect effect ){
	string funcName = string( effect )
	CChain_Effects[ funcName ] <- effect
}

array< CCEffect > function pickRandomEffects( array< CCEffect > availableEffects, int amount = 1 ){
	array< CCEffect > pickedEffects = []

	while( pickedEffects.len() != amount ){
		CCEffect effect
		while( true ){
			effect = availableEffects[ RandomInt( availableEffects.len() ) ]
			if( effect == WAVE_COMBINED ){
				availableEffects.fastremovebyvalue( WAVE_HORIZONTAL )
				availableEffects.fastremovebyvalue( WAVE_VERTICAL )
			}

			if( !pickedEffects.contains( effect ) )
				break
		}
		pickedEffects.append( effect )
	}

	return pickedEffects
}

CharChain function CChain_Create( vector anchor ){
	CharChain CC
	CC.anchor = anchor
	return CC
}

void function CChain_Clear( CharChain CC ){
	foreach( SegmentData SD in CC.segments ){
		RuiDestroyIfAlive( SD.rui )
		SD.rui = null
	}

	CC.segments = []
}

void function createSegment( SegmentData SD ){
	SD.rui 		= RuiCreate( $"ui/cockpit_console_text_top_left.rpak", clGlobal.topoCockpitHudPermanent, RUI_DRAW_COCKPIT, 0 )
	RuiSetInt( 		SD.rui, "maxLines", 	1 )
	RuiSetInt( 		SD.rui, "lineNum", 		1 )
	RuiSetString( 	SD.rui, "msgText", 		SD.msgText )
	RuiSetFloat2( 	SD.rui, "msgPos", 		SD.msgPos )
	RuiSetFloat(	SD.rui, "msgFontSize", 	SD.msgFontSize )
	RuiSetFloat(	SD.rui, "msgAlpha", 	SD.msgAlpha )
	RuiSetFloat(	SD.rui, "thicken", 		SD.thicken )
	RuiSetFloat3(	SD.rui, "msgColor", 	SD.msgColor )
}

void function CChain_SetString( CharChain CC, string text, bool resumePrevEffects = false ){
	CChain_Clear( CC )

	int visibleLetters = 0
	for( int i = 0; i < text.len(); i++ ){
		if( text.slice( i, i+1 ) != " " )
			visibleLetters++
	}

	for( int i = 0; i < text.len(); i++ ){
		string char = text.slice( i, i+1 )
		if( char == " " )
			continue

		SegmentData cSD
		cSD.msgPos = < CC.anchor.x + ( i * ( ( cSD.msgFontSize * 0.5 ) / GetScreenSize()[0] ) ), CC.anchor.y, CC.anchor.z >
		cSD.msgText = char
		cSD.index = i
		cSD.phaseOffset = ( i.tofloat() / visibleLetters.tofloat() ) * 3.0

		createSegment( cSD )
		CC.segments.append( cSD )
	}

	// if( resumePrevEffect && IsValid( CC.prevEffect ) )
	// 	CChain_StartEffect( CC, CC.prevEffect, CC.prevEffectArgs )

	if( resumePrevEffects ){
		foreach( string effectName, array<var> args in CC.prevEffects )
			CChain_StartEffect( CC, effectName, args )
	} else {
		CC.prevEffects = {}
	}
}

void function CChain_SetPos( CharChain CC, vector pos ){
	foreach( SegmentData SD in CC.segments ){
		SD.msgPos = < pos.x + ( SD.index * ( ( SD.msgFontSize * 0.5 ) / GetScreenSize()[0] ) ), pos.y, pos.z >
		RuiSetFloat2( SD.rui, "msgPos", SD.msgPos )
	}
}

void function CChain_SetFontSize( CharChain CC, float fontSize ){
	foreach( SegmentData SD in CC.segments ){
		SD.msgFontSize = fontSize
		RuiSetFloat( SD.rui, "msgFontSize", SD.msgFontSize )
	}
}

void function CChain_StartEffect( CharChain CC, string effectName, array<var> args = [] ){
	if( !( effectName in CChain_Effects ) ){
		// foreach( string s, CCEffect e in CChain_Effects )
		// 	printt( s, string( e ) )
		return
	}

	CC.prevEffects[ effectName ] <- args
	CCEffect effectFunc = CChain_Effects[ effectName ]

	foreach( SegmentData SD in CC.segments )
		thread effectFunc( SD, args )
}

void function WAVE_VERTICAL( SegmentData sD, array<var> args = [] ){
	for(;;) {
        float t = Time() * 3.0
        float a = 0.01 * sin( t + sD.phaseOffset )

		if( !IsValid( sD.rui ) )
			return

        RuiSetFloat2( sD.rui, "msgPos", < sD.msgPos.x, sD.msgPos.y + a, sD.msgPos.z > )
        WaitFrame()
    }
}

void function WAVE_HORIZONTAL( SegmentData sD, array<var> args = [] ){
	for(;;) {
        float t = Time() * 3.0
		float a = 0.01 * sin( t + sD.phaseOffset )

		if( !IsValid( sD.rui ) )
			return

        RuiSetFloat2( sD.rui, "msgPos", < sD.msgPos.x + a, sD.msgPos.y, sD.msgPos.z > )
        WaitFrame()
    }
}

void function WAVE_COMBINED( SegmentData sD, array<var> args = [] ){
    for(;;) {
        float t = Time() * 3.0
		float xOffset = 0.01 * sin( t + sD.phaseOffset )
		float yOffset = 0.01 * cos( t + sD.phaseOffset )

		if( !IsValid( sD.rui ) )
			return

        RuiSetFloat2( sD.rui, "msgPos", < sD.msgPos.x + xOffset, sD.msgPos.y + yOffset, 0.0 > )
        WaitFrame()
    }
}

void function ALPHA_FADE( SegmentData sD, array<var> args = [] ){
    for(;;) {
        float t = -Time() * 3.0
		float wave = sin( t + sD.phaseOffset )

        float alpha = clamp( wave, 0.0, 1.0 )

		if( !IsValid( sD.rui ) )
			return

        RuiSetFloat( sD.rui, "msgAlpha", alpha )
        WaitFrame()
    }
}

void function RGB( SegmentData sD, array<var> args = [] ){
    for(;;){
        float t = Time() * 3.0

		float r = 0.5 + 0.5 * sin( t * 1.0 + sD.phaseOffset )
		float g = 0.5 + 0.5 * sin( t * 1.0 + sD.phaseOffset + 2.0 )
		float b = 0.5 + 0.5 * sin( t * 1.0 + sD.phaseOffset + 4.0 )

        sD.msgColor = < clamp( r, 0.0, 1.0 ), clamp( g, 0.0, 1.0 ), clamp( b, 0.0, 1.0 ) >

		if( !IsValid( sD.rui ) )
			return

        RuiSetFloat3( sD.rui, "msgColor", sD.msgColor )
        WaitFrame()
    }
}

void function PULSE( SegmentData sD, array<var> args = [] ){
	for(;;){
		float scale = 1.0 + 0.2 * sin( Time() * 4.0 + sD.phaseOffset )

		if( !IsValid( sD.rui ) )
			return

		RuiSetFloat( sD.rui, "msgFontSize", sD.msgFontSize * scale )
		WaitFrame()
	}
}

void function BOUNCE( SegmentData sD, array<var> args = [] ){
	for(;;){
		bool shouldReverse = ( args.len() == 1 ? expect bool( args[0] ) : false )
		float bounce = clamp( sin( Time() * 5.0 - sD.phaseOffset ), 0.0, 1.0 )
		float yOffset = -0.015 * bounce

		if( !IsValid( sD.rui ) )
			return

		RuiSetFloat2( sD.rui, "msgPos", < sD.msgPos.x, sD.msgPos.y + yOffset, sD.msgPos.z > )
		WaitFrame()
	}
}

void function SHAKE( SegmentData sD, array<var> args = [] ){
	for(;;){
		float t = Time() * 24.0 + sD.phaseOffset * 8.0
		float xOffset = 0.0015 * sin( t * 1.7 )
		float yOffset = 0.0020 * cos( t * 2.3 )

		if( !IsValid( sD.rui ) )
			return

		RuiSetFloat2( sD.rui, "msgPos", < sD.msgPos.x + xOffset, sD.msgPos.y + yOffset, sD.msgPos.z > )
		WaitFrame()
	}
}

void function FLICKER( SegmentData sD, array<var> args = [] ){
	for(;;){
		float flash = sin( Time() * 18.0 + sD.phaseOffset * 11.0 )
		float alpha = flash > 0.88 ? 0.2 : 1.0

		if( !IsValid( sD.rui ) )
			return

		RuiSetFloat( sD.rui, "msgAlpha", alpha )
		WaitFrame()
	}
}

void function TYPEWRITER( SegmentData sD, array<var> args = [] ){
	// float revealAt = Time() + sD.phaseOffset * 0.5 //( args.len() == 1 ? expect float( args[0] ) : 0.5 )

	float revealAt = Time() + sD.index * ( args.len() == 1 ? expect float( args[0] ) : 0.1 )

	if( !IsValid( sD.rui ) )
		return
	RuiSetFloat( sD.rui, "msgAlpha", 0.0 )

	while( Time() < revealAt ){
		if( !IsValid( sD.rui ) )
			return
		WaitFrame()
	}

	if( IsValid( sD.rui ) )
		RuiSetFloat( sD.rui, "msgAlpha", sD.msgAlpha )
}

void function GLITCH( SegmentData sD, array<var> args = [] ){
	for(;;){
		float glitch = sin( Time() * 18.0 + sD.phaseOffset * 13.0 )
		float xOffset = glitch > 0.94 ? 0.02 * sin( Time() * 90.0 + sD.phaseOffset ) : 0.0
		float yOffset = glitch > 0.94 ? 0.01 * cos( Time() * 73.0 + sD.phaseOffset ) : 0.0

		if( !IsValid( sD.rui ) )
			return

		RuiSetFloat2( sD.rui, "msgPos", < sD.msgPos.x + xOffset, sD.msgPos.y + yOffset, sD.msgPos.z > )
		WaitFrame()
	}
}

void function SHINE( SegmentData sD, array<var> args = [] ){
	vector color = ( args.len() == 1 ? expect vector( args[0] ) : < 0.7, 0.08, 0.02 > )

    for(;;){
        float mult = 0.5 + 0.5 * sin( Time() * 5.0 - sD.phaseOffset * 3.0 )

		array<float> colors = [ 
			min( color.x + 0.3 * mult, 1.0 ), 
			min( color.y + 0.3 * mult, 1.0 ), 
			min( color.z + 0.3 * mult, 1.0 ) 
		]

        if( !IsValid( sD.rui ) )
            return

        RuiSetFloat3( sD.rui, "msgColor", < colors[0], colors[1], colors[2] > )
        WaitFrame()
    }
}