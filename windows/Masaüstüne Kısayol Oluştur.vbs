Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")

scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
targetVbs = fso.BuildPath(scriptDir, ChrW(304) & ChrW(351) & " Defteri.vbs")
desktopPath = shell.SpecialFolders("Desktop")
shortcutPath = fso.BuildPath(desktopPath, ChrW(304) & ChrW(351) & " Defteri.lnk")

Set lnk = shell.CreateShortcut(shortcutPath)
lnk.TargetPath = "wscript.exe"
lnk.Arguments = """" & targetVbs & """"
lnk.WorkingDirectory = scriptDir
lnk.IconLocation = "%SystemRoot%\System32\shell32.dll,21"
lnk.Description = ChrW(304) & ChrW(351) & " Defteri"
lnk.Save

MsgBox "Masa" & ChrW(252) & "st" & ChrW(252) & "ne 'Is Defteri' k" & ChrW(305) & "sayolu olu" & ChrW(351) & "turuldu!", 64, "Is Defteri"
