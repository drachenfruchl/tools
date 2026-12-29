global function MSChainloader_Init
global function MSChainloader_Add

DPrintData DPD = {
    color = < 255, 155, 255 >
    title = "MSChainloader :3"
    allocconsole = true
}

table< int, void functionref() > MSInits

void function debugPrint( var thing ){
    dtool_debugPrint( DPD, thing )
}

void function MSChainloader_Add( void functionref() InitFunc, int priority = 0 ){
	while( priority in MSInits ){
		debugPrint(
			format(
				"Tried to load '%s' into MSInits with priority %i, however it is already occupied by '%s' -> retrying with higher priority. . .",
				string( InitFunc ),
				priority,
				string( MSInits[ priority ] )
			)
		)
		priority++
	}

	MSInits[ priority ] <- InitFunc

	debugPrint( format( "Added '%s' to MSInits with priority %i", string( InitFunc ), priority ) )
}

void function MSChainloader_Init(){
	thread RunMSInits()
}

void function RunMSInits(){
	WaitFrame() // Enough time to delay the load so we can fake a loadorder of a gazillion billion million

	foreach( int priority, void functionref() InitFunc in MSInits ){
		float t_start = Time()

		debugPrint( format( "[%i] Running  '%s'", priority, string( InitFunc ) ) )
		InitFunc()
		debugPrint( format( "[%i] Finished '%s' in %.3fs", priority, string( InitFunc ), Time() - t_start ) )
	}
}