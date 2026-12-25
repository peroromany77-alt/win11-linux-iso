# Windows commands for PowerShell on Win11 Linux: each one goes through the Command Prompt translation.
foreach ($name in 'ipconfig','ping','tracert','pathping','netstat','getmac','arp','route','nslookup','netsh',
                  'tasklist','taskkill','systeminfo','sfc','chkdsk','format','diskpart','driverquery','wmic',
                  'winget','net','reg','regedit','findstr','ver','tree','attrib','mklink','robocopy','powercfg',
                  'shutdown','taskmgr','notepad','explorer','runas','winver','control','logoff','tolinux') {
    Set-Item -Path "function:global:$name" -Value ([scriptblock]::Create(
        "if (`$MyInvocation.ExpectingInput) { `$input | & /usr/libexec/win11-cmd /x $name @args } " +
        "else { & /usr/libexec/win11-cmd /x $name @args }"))
}
