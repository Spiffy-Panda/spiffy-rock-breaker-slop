extends RefCounted
## JSONL event logger for BreakerClone, designed for LLM consumption.
## See ../../CodeDocs/sources/scripts/game_log.md
##
## Why JSONL (weighed against plain text and YAML, with LLM analysis in mind):
##   - Plain text is unstructured; an LLM must parse free-form lines with brittle
##     heuristics and there's no schema guarantee.
##   - YAML is readable but its append/streaming story is poor (growing list or
##     `---` multi-doc separators) and indentation-sensitivity makes a truncated
##     tail (crash mid-write) hard to recover.
##   - JSONL = one self-describing JSON object per line: append-only, crash-safe
##     (a torn final line is simply skipped), streamable, and parsed reliably by
##     both tooling (jq) and LLMs. Each record carries an `iso` field so it stays
##     human-skimmable too.
##
## Two sinks: a JSONL file under user://logs (the on-disk record for desktop /
## headless runs) AND an echo of every line via print(). The echo is the only
## LLM-reachable channel in a web export, where the user:// file lives in the
## browser's virtual FS — there it surfaces in the browser console (and Claude's
## preview console-log tool). Headless runs carry the same stream on stdout.
class_name GameLog

const LOG_DIR := "user://logs"

var _file: FileAccess
var _seq: int = 0
var _session: String = ""
var _build: int = 0
var _echo: bool = true


func _init(build_number: int, echo: bool = true) -> void:
	_build = build_number
	_echo = echo
	_session = str(int(Time.get_unix_time_from_system()))
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var path := "%s/breaker_%s.jsonl" % [LOG_DIR, _session]
	_file = FileAccess.open(path, FileAccess.WRITE)
	log_event("session_start", {"log_path": ProjectSettings.globalize_path(path)})


## Append one event. Every record carries the envelope keys (seq, iso, ms,
## session, build, event) plus the caller's `fields`. Note: Godot's
## JSON.stringify emits keys alphabetically, so on-disk order is sorted, not
## insertion order — fine for JSONL, every record is still self-describing.
func log_event(event: String, fields: Dictionary = {}) -> void:
	_seq += 1
	var rec := {
		"seq": _seq,
		"iso": Time.get_datetime_string_from_system(),
		"ms": Time.get_ticks_msec(),
		"session": _session,
		"build": _build,
		"event": event,
	}
	for k in fields:
		rec[k] = fields[k]
	var line := JSON.stringify(rec)
	if _file:
		_file.store_line(line)
		_file.flush()
	if _echo:
		print(line)


func close() -> void:
	if _file:
		_file.flush()
		_file.close()
		_file = null
