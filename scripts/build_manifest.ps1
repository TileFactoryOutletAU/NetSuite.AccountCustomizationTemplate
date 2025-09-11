Write-Host "Building Install Manifest"

$SDFManifest = New-Object -TypeName System.Xml.XmlDocument
$SDFManifest.Load(".\src\manifest.xml")
$ProjectName = $SDFManifest.SelectSingleNode("manifest/projectname").InnerText
Write-Host $ProjectName

$FileBase = ".\src\FileCabinet"
$ObjectBase = ".\src\Objects"

$ManifestDir = "$FileBase\SuiteScripts\.installmanifest"
if (-not (Test-Path -Path $ManifestDir -PathType Container)) { New-Item -Path $ManifestDir -ItemType Directory | Out-Null }
$ManifestPath = Join-Path -Path $ManifestDir -ChildPath "$($ProjectName).json"
$Data = @{
    files = @()
    objects = @()
}

$Data.files = Get-ChildItem -Path $FileBase -Recurse -File 
    | Where-Object -FilterScript { $_.Name -inotlike ".*" }
    | Where-Object -FilterScript { $_.Directory.Name -inotlike ".*" }
    | Resolve-Path -Relative -RelativeBasePath $FileBase
    | ForEach-Object -Process { $_.Replace("\", "/") }

$ScriptTypes = @("suitelet", "usereventscript")

Get-ChildItem -Path $ObjectBase -Recurse -File
    | Where-Object -FilterScript { $_.Extension -eq ".xml" }
    | ForEach-Object -Process {
        $ObjectXml = New-Object -TypeName System.Xml.XmlDocument
        $ObjectXml.Load($_)

        $RootNode = $ObjectXml.FirstChild
        $ObjectType = $RootNode.LocalName

        $ObjectData = @{
            type = $ObjectType
            name = $RootNode.name
        }

        if ($ObjectType -iin $ScriptTypes) {
            $ObjectData["scriptid"] = $RootNode.Attributes["scriptid"].Value
            $ObjectData["filepath"] = $RootNode.scriptfile.Replace("[", "").Replace("]","")
        }
        $Data.objects += $ObjectData
    }

$Data | ConvertTo-Json | Out-File -FilePath $ManifestPath -Encoding utf8 -Force
