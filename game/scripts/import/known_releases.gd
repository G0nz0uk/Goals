class_name KnownReleases
extends RefCounted
## Disk images the port is verified against. Only hashes live here; never game data.

const ADF_SIZE := 901120

## SPS 1817 (v1.1) original disks. The same files are used by the WHDLoad
## installs (Mr. Larmer v0.96, StingRay v1.01) and by DIC images of the originals.
const SUPPORTED := {
	"3ea1b04c9f19cf518a2dc6ce23e6980307517e0f": {"disk": 1, "release": "Goal! v1.1 (SPS 1817)"},
	"e67852d0aabf67f9b115bad9ce9b2da2f5378f03": {"disk": 2, "release": "Goal! v1.1 (SPS 1817)"},
}

## Recognised but not usable. The value explains why.
const REJECTED := {
	"57892e147435c69c8b7d527716defa112039a1a1":
		"cracked v1.0 disk 1 ([cr SR]). This is a different version with a different file layout. Please use the SPS 1817 / WHDLoad disks.",
}


static func describe(sha1: String) -> Dictionary:
	if SUPPORTED.has(sha1):
		return SUPPORTED[sha1]
	return {}
