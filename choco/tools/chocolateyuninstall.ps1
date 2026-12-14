# The unzipped files go away with the package; only the Start menu entry
# is left to remove.
$ErrorActionPreference = 'Stop'
$programs = [Environment]::GetFolderPath('CommonPrograms')
Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $programs 'Money Converter.lnk')
