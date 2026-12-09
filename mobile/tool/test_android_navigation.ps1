param([Parameter(Mandatory = $true)][string]$DeviceId)
$ErrorActionPreference = 'Stop'

# Host riêng để kiểm tra mã production trên Android bằng dữ liệu RAM trong test.
# Application ID khác app nhà thuốc, không dùng tài khoản hoặc Backend thật.
$mobileRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$fixtureRoot = [IO.Path]::GetFullPath((Join-Path $mobileRoot 'build/navigation_fixture'))
if (!$fixtureRoot.StartsWith($mobileRoot + [IO.Path]::DirectorySeparatorChar)) {
    throw 'Fixture must remain inside mobile/build.'
}
$previousLocation = Get-Location
try {
    Set-Location -LiteralPath $mobileRoot
    if (!(Test-Path -LiteralPath (Join-Path $fixtureRoot 'pubspec.yaml'))) {
        & flutter create --platforms android --org vn.lanyenpharmacy --project-name navigation_fixture --no-pub $fixtureRoot
        if ($LASTEXITCODE -ne 0) { throw 'Could not create Android fixture.' }
    }
    $gradleFile = Join-Path $fixtureRoot 'android/app/build.gradle.kts'
    if (![IO.File]::ReadAllText($gradleFile).Contains('applicationId = "vn.lanyenpharmacy.navigation_fixture"')) {
        throw 'Unexpected application ID. Refusing to install this fixture.'
    }
    $utf8 = [Text.UTF8Encoding]::new($false)
    $rootYaml = [IO.File]::ReadAllText((Join-Path $mobileRoot 'pubspec.yaml'))
    $assetIndex = $rootYaml.IndexOf("`nflutter:")
    if ($assetIndex -lt 0) { throw 'Missing Flutter asset configuration.' }
    $fixtureYaml = @'
name: navigation_fixture
publish_to: none
environment:
  sdk: ^3.13.0
dependencies:
  flutter:
    sdk: flutter
  lan_yen_pharmacy:
    path: ../..
dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
'@
    [IO.File]::WriteAllText((Join-Path $fixtureRoot 'pubspec.yaml'), $fixtureYaml + $rootYaml.Substring($assetIndex), $utf8)
    $assetDestination = Join-Path $fixtureRoot 'assets'
    New-Item -ItemType Directory -Force $assetDestination | Out-Null
    Copy-Item -Path (Join-Path $mobileRoot 'assets/*') -Destination $assetDestination -Recurse -Force
    $testDirectory = Join-Path $fixtureRoot 'integration_test'
    New-Item -ItemType Directory -Force $testDirectory | Out-Null
    [IO.File]::WriteAllText((Join-Path $testDirectory 'navigation_test.dart'), @'
import 'package:integration_test/integration_test.dart';
import '../../../test/navigation_android_test.dart' as regression;
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  regression.main();
}
'@, $utf8)
    $properties = Join-Path $fixtureRoot 'android/gradle.properties'
    $configuration = [IO.File]::ReadAllText($properties)
    # Tránh lỗi Kotlin incremental khi pub cache nằm C: còn dự án nằm D:.
    if (!$configuration.Contains('kotlin.incremental=false')) {
        [IO.File]::AppendAllText($properties, "`nkotlin.incremental=false`nkotlin.compiler.execution.strategy=in-process`n", $utf8)
    }
    Set-Location -LiteralPath $fixtureRoot
    & flutter test integration_test/navigation_test.dart -d $DeviceId
    if ($LASTEXITCODE -ne 0) { throw 'Android navigation test failed; inspect the Flutter test log.' }
} finally {
    Set-Location -LiteralPath $previousLocation
}
