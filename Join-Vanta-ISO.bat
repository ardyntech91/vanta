@echo off
rem Joins the three Vanta ISO parts into one ISO file.
rem Put this file in the same folder as vanta-iso.part1, vanta-iso.part2
rem and vanta-iso.part3, then double-click it.
cd /d "%~dp0"
if not exist "vanta-iso.part1" goto missing
if not exist "vanta-iso.part2" goto missing
if not exist "vanta-iso.part3" goto missing
echo Joining the three parts. This takes a minute...
copy /b /y "vanta-iso.part1"+"vanta-iso.part2"+"vanta-iso.part3" "live-image-amd64.hybrid.iso"
echo.
echo Done. The ISO is: live-image-amd64.hybrid.iso
echo Check it with: certutil -hashfile live-image-amd64.hybrid.iso SHA256
pause
exit /b 0
:missing
echo Put this file next to vanta-iso.part1, vanta-iso.part2 and vanta-iso.part3 and run it again.
pause
exit /b 1
