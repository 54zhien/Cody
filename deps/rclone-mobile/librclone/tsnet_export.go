package main

// C entry points for the embedded Tailscale node (deps/rclone-mobile/tsnet).
// Functions returning char* return a malloc'd JSON string the caller frees
// with PsycheTsFreeString: {"ok":true[,"result":...]} or {"ok":false,"error":"..."}.

/*
#include <stdlib.h>

typedef void (*psyche_ts_log_fn)(const char *line);
static void psyche_ts_call_log(psyche_ts_log_fn fn, const char *line) { if (fn) fn(line); }
*/
import "C"

import (
	"encoding/json"
	"sync"
	"time"
	"unsafe"

	"github.com/54zhien/psyche-rclone/tsnet"
)

var (
	tsLogMu sync.Mutex
	tsLogFn C.psyche_ts_log_fn
)

func tsResult(extra string, err error) *C.char {
	if err != nil {
		b, _ := json.Marshal(map[string]any{"ok": false, "error": err.Error()})
		return C.CString(string(b))
	}
	if extra != "" {
		return C.CString(`{"ok":true,"result":` + extra + `}`)
	}
	return C.CString(`{"ok":true}`)
}

// PsycheTsSetLogger registers where the node's log lines go (the app forwards
// them to AppLogger). NULL turns logging off.
//
//export PsycheTsSetLogger
func PsycheTsSetLogger(fn C.psyche_ts_log_fn) {
	tsLogMu.Lock()
	tsLogFn = fn
	tsLogMu.Unlock()
	if fn == nil {
		tsnet.SetLogger(nil)
		return
	}
	tsnet.SetLogger(func(line string) {
		tsLogMu.Lock()
		f := tsLogFn
		tsLogMu.Unlock()
		cs := C.CString(line)
		C.psyche_ts_call_log(f, cs)
		C.free(unsafe.Pointer(cs))
	})
}

// PsycheTsSetDefaultRouteInterface passes the OS default interface name (from
// NWPathMonitor, e.g. "en0" / "pdp_ip0") to the node's network monitor.
//
//export PsycheTsSetDefaultRouteInterface
func PsycheTsSetDefaultRouteInterface(ifName *C.char) {
	tsnet.SetDefaultRouteInterface(C.GoString(ifName))
}

// PsycheTsStart starts the node. authKey may be empty (interactive login; the
// AuthURL then shows up in PsycheTsStatus).
//
//export PsycheTsStart
func PsycheTsStart(authKey, hostname, stateDir *C.char) *C.char {
	return tsResult("", tsnet.Start(C.GoString(authKey), C.GoString(hostname), C.GoString(stateDir)))
}

// PsycheTsSetAcceptRoutes accepts (1) or ignores (0) subnet routes that
// peers advertise. Tailscale defaults to accepting; the app sets its own
// setting (default off) after PsycheTsStart.
//
//export PsycheTsSetAcceptRoutes
func PsycheTsSetAcceptRoutes(on C.int) *C.char {
	return tsResult("", tsnet.SetAcceptRoutes(on != 0))
}

// PsycheTsStop stops the SOCKS listener and the node (the login is kept).
//
//export PsycheTsStop
func PsycheTsStop() *C.char {
	return tsResult("", tsnet.Stop())
}

// PsycheTsLogout signs the node out and stops it.
//
//export PsycheTsLogout
func PsycheTsLogout() *C.char {
	return tsResult("", tsnet.Logout())
}

// PsycheTsStatus returns the node status as JSON.
//
//export PsycheTsStatus
func PsycheTsStatus() *C.char {
	return tsResult(tsnet.StatusJSON(), nil)
}

// PsycheTsRoutes returns the prefixes currently reachable through the tailnet
// and the MagicDNS suffix.
//
//export PsycheTsRoutes
func PsycheTsRoutes() *C.char {
	return tsResult(tsnet.RoutesJSON(), nil)
}

// PsycheTsDialTest dials addr ("host:port") through the tailnet.
//
//export PsycheTsDialTest
func PsycheTsDialTest(addr *C.char, timeoutMs C.int) *C.char {
	d, err := tsnet.DialTest(C.GoString(addr), time.Duration(timeoutMs)*time.Millisecond)
	if err != nil {
		return tsResult("", err)
	}
	b, _ := json.Marshal(map[string]any{"ms": d.Milliseconds()})
	return tsResult(string(b), nil)
}

// PsycheTsListenSocks starts a local SOCKS5 proxy on addr ("127.0.0.1:0" picks
// a port). The result carries the bound address and generated credentials.
//
//export PsycheTsListenSocks
func PsycheTsListenSocks(addr *C.char) *C.char {
	return tsResult(tsnet.ListenSocks(C.GoString(addr)))
}

// PsycheTsFreeString frees a string returned by the functions above.
//
//export PsycheTsFreeString
func PsycheTsFreeString(s *C.char) {
	C.free(unsafe.Pointer(s))
}
