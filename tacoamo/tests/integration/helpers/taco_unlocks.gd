class_name TacoUnlocks
extends RefCounted
## Sandbox for the player unlock save (`PlayerUnlockSaveManager`), so tests can complete unlock requirements
## without leaving them in the dev profile's save.
##
##   TacoUnlocks.begin()                  # swap in a fresh, empty PlayerUnlockSaveData (call in before_each / the test)
##   TacoUnlocks.complete("UNLOCK_X")     # complete a registered requirement by id (saves to the dev profile file)
##   await TacoUnlocks.settle()           # wait for the game's async save backup (see below) before reading/ending
##   TacoUnlocks.reload()                 # re-read the save file from disk into the manager (proves persistence)
##   TacoUnlocks.end()                    # restore the original data and re-save it (call in after_each)
##
## `begin()`/`end()` are idempotent, so calling `end()` without `begin()` is safe.

static var _original: PlayerUnlockSaveData = null
static var _active: bool = false


static func begin() -> PlayerUnlockSaveData:
	if not _active:
		_original = PlayerUnlockSaveManager._data
		_active = true
	PlayerUnlockSaveManager._data = PlayerUnlockSaveData.new()
	return PlayerUnlockSaveManager._data


## Returns true if it re-saved the original data (then `await TacoUnlocks.pause()` before the next test touches the file).
static func end() -> bool:
	if not _active:
		return false
	var sandbox := PlayerUnlockSaveManager._data
	PlayerUnlockSaveManager._data = _original
	# Only touch the disk if the sandbox wrote to it (completing/discovering saves), to keep tests from racing on the save file.
	var saved := sandbox != null and (not sandbox.completedUnlockRequirementIds.is_empty() or not sandbox.discoveredIds.is_empty())
	if saved:
		PlayerUnlockSaveManager.saveData()
	_original = null
	_active = false
	return saved


## Completes the requirement with this id (as the real unlock flow does) and returns true if it was newly completed.
static func complete(req_id: String) -> bool:
	var req := GetUnlockReq.getById(req_id)
	assert(req != null, "TacoUnlocks.complete: unknown requirement id '%s'" % req_id)
	return PlayerUnlockSaveManager.getUnlockData().completeUnlockRequirement(req)


## Every save of the unlock file also starts an async backup copy on a worker thread (BackupManager). Two saves or a
## save and a read within a few ms can race with it ("Failed to back up ..." push_error fails the test), so wait a
## moment after anything that saved. Does nothing when the sandbox never saved.
static func settle() -> void:
	var sandbox := PlayerUnlockSaveManager._data
	if sandbox == null or (sandbox.completedUnlockRequirementIds.is_empty() and sandbox.discoveredIds.is_empty()):
		return
	await pause()


static func pause() -> void:
	await Engine.get_main_loop().create_timer(0.3).timeout


## Replaces the manager's data with what is on disk (the profile save file).
static func reload() -> void:
	PlayerUnlockSaveManager.loadData()
