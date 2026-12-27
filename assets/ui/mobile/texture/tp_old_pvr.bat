
rem D:\TexturePacker\bin\TexturePacker.exe  --help


rem 旧版本PT245生成pvr文件
rem 注：不要设大于2048的size 某些手机、模拟器会有问题！！！！

set PARAM=--format xml --max-size 2048 --shape-padding 2 --border-padding 2 --disable-rotation --algorithm MaxRects --opt PVRTC4 --no-trim --dither-fs-alpha 

set INPUT1= uitex
set OUTPT1= --sheet ./uitex.pvr --data .\__tmp__uitex.xml


set INPUT2= uitex2
set OUTPT2= --sheet ./uitex2.pvr --data .\__tmp__uitex2.xml


set INPUT3= uitex3
set OUTPT3= --sheet ./uitex3.pvr --data .\__tmp__uitex3.xml

set INPUT4= uitcomm1
set OUTPT4= --sheet ./uicomm1.pvr --data .\__tmp__uitcomm1.xml

set INPUT6= uitex4
set OUTPT6= --sheet ./uitex4.pvr --data .\__tmp__uitex4.xml

set INPUT7= ar
set OUTPT7= --sheet ./uitexar.pvr --data .\__tmp__uitexar.xml

rem set INPUT5= uitpc
rem set OUTPT5= --sheet ./uipc.pvr --data .\__tmp__uitpc.xml


del  .\ui*.pvr

D:\TexturePacker\bin\TexturePacker.exe  %INPUT1%  %PARAM%  --width 2048 --height 2048  %OUTPT1%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT2%  %PARAM%  --width 2048 --height 2048  %OUTPT2%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT3%  %PARAM%  --width 2048 --height 2048  %OUTPT3%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT4%  %PARAM%  %OUTPT4%

rem D:\TexturePacker\bin\TexturePacker.exe  %INPUT5%  %PARAM%  %OUTPT5%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT6%  %PARAM%  --width 2048 --height 2048  %OUTPT6%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT7%  %PARAM%  --width 2048 --height 2048  %OUTPT7%

del  .\__tmp__ui*.xml

pause
