
rem D:\TexturePacker\bin\TexturePacker.exe  --help


rem 旧版本PT245生成pvr文件
rem 注：不要设大于2048的size 某些手机、模拟器会有问题！！！！

set PARAM=--format xml --max-size 2048 --shape-padding 2 --border-padding 2 --disable-rotation --algorithm MaxRects --opt PVRTC4 --no-trim --dither-fs-alpha 

set INPUT1= Map paper
set OUTPT1= --sheet ./Map paper.pvr --data .\__tmp__uitex.xml


set INPUT2= uitex
set OUTPT2= --sheet ./uitex.pvr --data .\__tmp__uitex.xml


set INPUT3= uitex2
set OUTPT3= --sheet ./uitex2.pvr --data .\__tmp__uitex2.xml


set INPUT4= uitex3
set OUTPT4= --sheet ./uitex3.pvr --data .\__tmp__uitex3.xml

set INPUT6= uitcomm1
set OUTPT6= --sheet ./uicomm1.pvr --data .\__tmp__uitcomm1.xml

set INPUT7= uitex4
set OUTPT7= --sheet ./uitex4.pvr --data .\__tmp__uitex4.xml

set INPUT8= ar
set OUTPT8= --sheet ./uitexar.pvr --data .\__tmp__uitexar.xml

rem set INPUT5= uitpc
rem set OUTPT5= --sheet ./uipc.pvr --data .\__tmp__uitpc.xml


del  .\ui*.pvr

D:\TexturePacker\bin\TexturePacker.exe  %INPUT1%  %PARAM%  --width 2048 --height 2048  %OUTPT1%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT2%  %PARAM%  --width 2048 --height 2048  %OUTPT2%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT3%  %PARAM%  --width 2048 --height 2048  %OUTPT3%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT4%  %PARAM%  --width 2048 --height 2048  %OUTPT4%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT6%  %PARAM%  %OUTPT6%

rem D:\TexturePacker\bin\TexturePacker.exe  %INPUT5%  %PARAM%  %OUTPT5%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT7%  %PARAM%  --width 2048 --height 2048  %OUTPT7%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT8%  %PARAM%  --width 2048 --height 2048  %OUTPT8%

del  .\__tmp__ui*.xml

pause
