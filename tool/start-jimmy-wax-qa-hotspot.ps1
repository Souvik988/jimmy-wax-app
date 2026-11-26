Add-Type -AssemblyName System.Runtime.WindowsRuntime
function Await-WinRtOperation([object]$operation, [Type]$resultType) {
  $asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1
  } | Select-Object -First 1
  $task = $asTask.MakeGenericMethod($resultType).Invoke($null, @($operation))
  $task.Wait()
  return $task.Result
}
$networkInfo = [Windows.Networking.Connectivity.NetworkInformation, Windows, ContentType=WindowsRuntime]
$tetherType = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager, Windows, ContentType=WindowsRuntime]
$configType = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringAccessPointConfiguration, Windows, ContentType=WindowsRuntime]
$operationResultType = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult, Windows, ContentType=WindowsRuntime]
$profile = $networkInfo::GetInternetConnectionProfile()
$manager = $tetherType::CreateFromConnectionProfile($profile)
$config = New-Object $configType
$config.Ssid = 'JimmyWax-QA'
$config.Passphrase = 'JimmyWax2026'
Await-WinRtOperation $manager.ConfigureAccessPointAsync($config) $operationResultType | Out-Null
$operationResult = Await-WinRtOperation $manager.StartTetheringAsync() $operationResultType
[PSCustomObject]@{Status=$operationResult.Status.ToString();AdditionalErrorMessage=$operationResult.AdditionalErrorMessage;State=$manager.TetheringOperationalState.ToString();Ssid=$config.Ssid;Passphrase=$config.Passphrase} | Format-List
