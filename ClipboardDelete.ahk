; Windows 11 clipboard history (Win+V) no longer deletes selected item via the Delete key.
; This script does "Tab -> Enter -> Right -> Enter" on selected item when pressing the Delete key in the clipboard history window, thus deleting the item that way.
#Requires AutoHotkey v2.0
#SingleInstance Force

; A flag that clipboard history is open (started by Win+V).
; Needs to be done this way, since clipboard history window cannot be detected reliably (e.g. via WinActive method or via UIA library).
global ClipboardHistoryIsOpen := false
global ClipboardHistoryInputHook := ""

; Mark clipboard history as open and start watching the input.
ClipboardHistory_Opening() {
    global ClipboardHistoryIsOpen := true
    ClipboardHistory_StartInputWatch()
}

; Mark clipboard history as closed and stop watching the input.
ClipboardHistory_Closing() {
    global ClipboardHistoryIsOpen := false
    global ClipboardHistoryInputHook
    try ClipboardHistoryInputHook.Stop()
}

; Start watching the input to determine whether the clipboard history is still open.
ClipboardHistory_StartInputWatch() {
    global ClipboardHistoryIsOpen
    global ClipboardHistoryInputHook

    if !ClipboardHistoryIsOpen
        return

    try ClipboardHistoryInputHook.Stop()
    ih := InputHook("V")    ; "V" = visible -> pass keys through to the apps (the hook still observes them)
    ih.KeyOpt("{All}", "E") ; "E" = end key -> any key ends the wait and runs OnEnd (sets EndKey)
    ih.OnEnd := ClipboardHistory_OnInputEnd
    ClipboardHistoryInputHook := ih
    ih.Start()
}

; Once any key besides arrows or Delete is pressed, the clipboard history is being closed -> stop watching for input and change the flag.
ClipboardHistory_OnInputEnd(ih) {
    key := ih.EndKey
    if (key = "Up" || key = "Down" || key = "Left" || key = "Right" ||
        key = "NumpadUp" || key = "NumpadDown" || key = "NumpadLeft" || key = "NumpadRight" ||
        key = "Delete" || key = "Del" || key = "NumpadDel") {
        ClipboardHistory_StartInputWatch()
        return
    }

    ClipboardHistory_Closing()
}

; Open "..." setting on the highlighted row and then press the bin button -> do that by pressing "Tab -> Enter -> Right -> Enter".
ClipboardHistory_Delete() {
    ; do the regular Delete if the clipboard history is not open
    if !ClipboardHistoryIsOpen {
        Send "{Delete}"
        return
    }

    ; temporarily stop watching the input during the subsequent key sequence, so that it keeps the flag open
    global ClipboardHistoryInputHook
    try ClipboardHistoryInputHook.Stop()

    SetKeyDelay 10, 10

    ; after a delete, the actual keyboard focus jumps to the first item despite the highlight being potentially on another item ->
    ; -> sync the highlight and focus by pressing Right+Left to go cyclically one item down and then back up
    Sleep 80
    Send "{Right}"
    Sleep 30
    Send "{Left}"
    Sleep 30

    ; do the "delete via menu" sequence
    Send "{Tab}"
    Sleep 30
    Send "{Enter}"
    Sleep 500
    Send "{Right}"
    Sleep 30
    Send "{Enter}"

    ; ensure clipboard mode after the delete
    global ClipboardHistoryIsOpen := true
    ClipboardHistory_StartInputWatch()
}

; Delete needs to be set globally, because clipboard history window cannot be detected reliably.
$Delete::ClipboardHistory_Delete()

; Mark clipboard history as open when Win+V is pressed.
~#v::ClipboardHistory_Opening()

; Any mouse click means the clipboard history is being closed.
~*LButton::ClipboardHistory_Closing()
~*RButton::ClipboardHistory_Closing()
~*MButton::ClipboardHistory_Closing()
~*XButton1::ClipboardHistory_Closing()
~*XButton2::ClipboardHistory_Closing()
