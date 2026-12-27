
rem  =====================================================
rem   不要使用这个脚本, 请使用另外一个 [ tp_old_pvr.bat ]
rem  =====================================================

pause

exit;

pause

rem D:\TexturePacker463\bin\TexturePacker.exe  --help

rem 新版本PT463生成pvr格式
rem --opt PVRTCI_4BPP_RGBA 

set PARAM=--pvr-quality best --opt PVRTCI_4BPP_RGBA --alpha-handling PremultiplyAlpha 


set INPUT0= Map paper.png
set OUTPT0= Map paper.pvr

set INPUT0= uicomm1.png
set OUTPT0= uicomm1.pvr

set INPUT1= uitex.png
set OUTPT1= uitex.pvr

set INPUT2= uitex2.png
set OUTPT2= uitex2.pvr

set INPUT3= uitex3.png
set OUTPT3= uitex3.pvr

set INPUT4= uitex4.png
set OUTPT4= uitex4.pvr

del  .\ui*.pvr

set DITHER= 

D:\TexturePacker463\bin\TexturePacker.exe  %INPUT0% --sheet %OUTPT0%  %PARAM% %DITHER%
D:\TexturePacker463\bin\TexturePacker.exe  %INPUT1% --sheet %OUTPT1%  %PARAM% %DITHER%
D:\TexturePacker463\bin\TexturePacker.exe  %INPUT2% --sheet %OUTPT2%  %PARAM% %DITHER%
D:\TexturePacker463\bin\TexturePacker.exe  %INPUT3% --sheet %OUTPT3%  %PARAM% %DITHER%
D:\TexturePacker463\bin\TexturePacker.exe  %INPUT4% --sheet %OUTPT4%  %PARAM% %DITHER%
D:\TexturePacker463\bin\TexturePacker.exe  %INPUT5% --sheet %OUTPT5%  %PARAM% %DITHER%


pause
