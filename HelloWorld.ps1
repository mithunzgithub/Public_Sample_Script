Write-Output "Hello from GitHub remote execution!"
"Executed on: $env:COMPUTERNAME"
Get-Date

$LogFolder = "C:\Temp\ACFB-Test\ACFB\Unsigned"

# NEW: Check if folder exists, if not, create it with error handling
If (!(Test-Path -Path $LogFolder)) {
    Try {
        New-Item -ItemType Directory -Path $LogFolder -Force | Out-Null
        Write-Host "Log folder created successfully."
    } Catch {
        Write-Host "Error creating log folder: $($_.Exception.Message)"
        Exit
    }
}

$LogFile = "$LogFolder\CLM_Validation_Log-check.txt"

# Function to write logs with error handling
Function Write-Log {
    Param([string]$Message)
    $Entry = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $Message"
    Try {
        $Entry | Out-File -FilePath $LogFile -Append
        Write-Host $Message
    } Catch {
        Write-Host "Error writing to log file: $($_.Exception.Message)"
        Exit
    }
}

Write-Log "--- Starting Language Mode Validation ---"

# 1. Identify Current Language Mode
$CurrentMode = $ExecutionContext.SessionState.LanguageMode
Write-Log "CURRENT MODE: $CurrentMode"

# 2. Function using Add-Type (Restricted in CLM)
# CLM prevents compiling C# code to prevent arbitrary memory access.
Function Test-DotNetCompilation {
    Write-Log "[Testing] Attempting to compile C# code via Add-Type..."
    Try {
        Add-Type -TypeDefinition @"
            public class Proof {
                public static string GetMessage() { return "C# Compilation Successful!"; }
            }
"@
        $Result = [Proof]::GetMessage()
        Write-Log "[Success] Result: $Result"
    } Catch {
        Write-Log "[Blocked/Failed] Add-Type is restricted. Error: $($_.Exception.Message)"
    }
}

# 3. Function using COM Objects (Restricted in CLM)
# CLM blocks most COM objects (like WScript.Shell) to prevent system-level escapes.
Function Test-ComObject {
    Write-Log "[Testing] Attempting to create a COM Object (WScript.Shell)..."
    Try {
        $Shell = New-Object -ComObject WScript.Shell
        Write-Log "[Success] COM Object created successfully."
    } Catch {
        Write-Log "[Blocked/Failed] COM Object creation is restricted. Error: $($_.Exception.Message)"
    }
}

# 4. Function using Non-Whitelisted .NET Classes (Restricted in CLM)
# CLM only allows specific .NET types. Math classes are usually allowed, 
# but direct Win32 API calls or complex types like System.Net.HttpListener are blocked.
Function Test-RestrictedType {
    Write-Log "[Testing] Attempting to use restricted .NET Type (HttpListener)..."
    Try {
        $Listener = New-Object System.Net.HttpListener
        Write-Log "[Success] Restricted .NET Type instantiated."
    } Catch {
        Write-Log "[Blocked/Failed] .NET Type is restricted. Error: $($_.Exception.Message)"
    }
}

# Execute Tests
Test-DotNetCompilation
Test-ComObject
Test-RestrictedType

Write-Log "--- Validation Complete. Check $LogFile for details. ---"
