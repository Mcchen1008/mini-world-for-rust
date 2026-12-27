
t_ad_data = {
	curADCallBack = nil;
	onlineRoomFailNum = 0,
	positionId = 0;
	
	exchangeNpcTrade = {},
	fruitInfo = {},

	canShow = function(position, extraInfo)
		local ad_info = nil;
		if AccountManager.ad_position_info  then
			ad_info = AccountManager:ad_position_info(position);
		end
		print("kekeke ad_info", ad_info);
		if ad_info then
			t_ad_data.positionId = position;
			if ClientMgr.AdvertisementsLoadStatus and not ClientMgr:AdvertisementsLoadStatus(ad_info.platform_id, tonumber(position)) then
				return false;
			end

			if ad_info.iscoding or ad_info.position_id == nil or ad_info.platform_id == nil then
				return false;
			else
				if extraInfo then
					if position == 4 then		--npc交易兑换物品
						if extraInfo.isLock then
							return false;
						else
							if extraInfo.tradeType == 1 then	--星星购买
								local rewardValue = 5;	--默认奖励5个星星
								if ad_info.extra and ad_info.extra.type == 1 then
									rewardValue = ad_info.extra.value
								end
								local getNum = math.floor(rewardValue/(extraInfo.price/extraInfo.num));
								if getNum > 0 then
									return true;
								end
							else
								return false;
							end
						end
					elseif position == 7 then	--分享获得迷你豆
						if extraInfo.dayTimes >= 5 or extraInfo.weekTimes >= 20 then
							return false;
						else
							return true;
						end
					end
				else
					if position == 6 then 	--联机失败
						local condition = 2;
						if ad_info.extra and ad_info.extra.type == 3 then
							condition = ad_info.extra.condition;
						end
						print("kekeke position", t_ad_data.onlineRoomFailNum, condition)
						if t_ad_data.onlineRoomFailNum >= condition then	--只要计数满足条件，不管玩家选择看不看广告，都清掉计数
							t_ad_data.onlineRoomFailNum = 0;
							return true;
						else
							return false;
						end
					else
						return true;	
					end
				end
			end
		else
			return false;
		end
	end,

	getWatchADIDAndType = function(position)
		local ad_info = AccountManager:ad_position_info(position);
		--[[
		if ad_info.platform_id == 1001 then	--NGA广告
			if ad_info.type == 1 then		--视频广告
				return "NGAVideoAd";
			end
		elseif ad_info.platform_id == 1002 then	--玉米广告
			if ad_info.type == 1 then		--视频
				return "YumiMediaAd";
			end
		end
		]]

		if ad_info.type and ad_info.platform_id then
			local type = tostring(ad_info.type);
			return type, ad_info.platform_id;
		else
			print("kekeke ad_type or ad_platform_id is nil");
			return nil,nil;
		end
	end,
}

function StatisticsAD(type, position, reward)
	local ad_info = nil;
	if AccountManager.ad_position_info then
		ad_info = AccountManager:ad_position_info(position);
	end
	if ad_info == nil then
		Log("StatisticsAD ad_info is nil")
		return 
	end

	Log("StatisticsAD ad_info = "..(table.tostring and table.tostring(ad_info) or ''))

	if type == 'show' and ad_info.platform_id then -- 按钮显示
		statisticsGameEvent(1300, "%s", ad_info.platform_id, "%s", ad_info.position_id)
		if (ad_info.platform_id == 1010 or ad_info.platform_id == "1010") and (ad_info.position_id == 15 or ad_info.position_id == "15") then
			SdkAdShow()
		end
	elseif type == 'onclick' and ad_info.platform_id then
		statisticsGameEvent(1301, "%s", ad_info.platform_id, "%s", ad_info.position_id );
	elseif type == 'finish' and ad_info.platform_id then
		local rewardName = nil;
		local rewardNum = nil;
		if ad_info.extra then
			if ad_info.extra.type == 1 or ad_info.extra.type == '1' then
				rewardName = 'npc_trade';	
				if reward then
					rewardName = rewardName..reward.Name;
					rewardNum = reward.Num;
				end
			elseif ad_info.extra.type == 2 or ad_info.extra.type == '2' then
				rewardName = 'Shortening_fruit_growth_time';
				rewardNum = ad_info.extra.value;
			elseif ad_info.extra.type == 3 or ad_info.extra.type == '3' then
				rewardName = 'Online_Failure_Reward';
				rewardNum = ad_info.extra.value;
			elseif ad_info.extra.type == 4 or ad_info.extra.type == '4' then
				rewardName = 'Situ_Revive';
			elseif ad_info.extra.type == 5 or ad_info.extra.type == '5' then
				rewardName = 'NPC_Refresh_Goods';
			elseif ad_info.extra.type == 6 or ad_info.extra.type == '6' then
				rewardName = 'Share_Reward_MiniBean';
			end
		end

		if rewardName and rewardNum then
			statisticsGameEvent(1302, "%s", ad_info.platform_id, "%s", ad_info.position_id, "%s", rewardName, "%d", rewardNum);
		elseif rewardName then
			statisticsGameEvent(1302, "%s", ad_info.platform_id, "%s", ad_info.position_id, "%s", rewardName);
		else
			statisticsGameEvent(1302, "%s", ad_info.platform_id, "%s", ad_info.position_id);
		end
	elseif type == 'load' and ad_info.platform_id then
		statisticsGameEvent(1303, "%s", ad_info.platform_id, "%s", ad_info.position_id)
	elseif type == 'ready' and ad_info.platform_id then
		statisticsGameEvent(1304, "%s", ad_info.platform_id, "%s", ad_info.position_id)
	end
end

function OnStatisticsAdEvent(type, positionId)
	ClientMgr:testForLogcat("OnStatisticsAdEvent():1 type = " .. tostring(type) .. " | positionId = " .. tostring(positionId) )
	StatisticsAD(type, positionId)
	ClientMgr:testForLogcat("OnStatisticsAdEvent():2")
end

--result 1001 成功 1002失败 2000配置错误 3000SDK后台没有配广告
function OnWatchADResult(result)
	Log("kekeke ad_info result:"..result);
	if result == PLAYAD_SUCCESS then
		t_ad_data.curADCallBack();
	elseif result == PLAYAD_FAILED then
		ShowGameTips(GetS(4972), 3);
	elseif result == PLAYAD_UNPREPARED then
		ShowGameTips(GetS(4980));
	elseif result == REQAD_CONFIG_FAILED then
		ShowGameTips(GetS(4973), 3);
	elseif result == REQAD_SDK_FAILED then
		ShowGameTips(GetS(4977), 3);
	else
		ShowGameTips(GetS(4980), 3);
	end
end

--看广告复活
function OnReqWatchADRevive(data, btnName)
	Log("OnReqWatchADRevive");

	if btnName == nil or btnName == 'right' then		
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(2);
		if curWatchADType then
			t_ad_data.curADCallBack = OnRespWatchADRevive;
			ClientMgr:reqSdkAD(curWatchADType, id,2)
		end
	end
end

function OnRespWatchADRevive()
	Log("OnRespWatchADRevive");
	AccountManager:ad_finish(2);
	StatisticsAD('finish', 2);
	if ClientCurGame:getMainPlayer():revive(2) then
		local deathFrame = getglobal("DeathFrame");
		deathFrame:Hide();
	end
end

--看广告刷新交易货品
function OnReqWatchADRefreshNpcTrade(data, btnName)
	Log("OnReqWatchADRefreshNpcTrade");

	if btnName == nil or btnName == 'right' then
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(3);
		if curWatchADType then
			t_ad_data.curADCallBack = OnRespWatchADRefreshNpcTrade;
			ClientMgr:reqSdkAD(curWatchADType, id,3)
		end
	end
end

function OnRespWatchADRefreshNpcTrade()
	Log("OnRespWatchADRefreshNpcTrade");
	AccountManager:ad_finish(3);
	StatisticsAD('finish', 3);
	CurMainPlayer:npcTrade(0, 0, true);
end

--看广告交换货品
function OnReqWatchADExchangeNpcTrade(data, btnName)
	Log("OnReqWatchADExchangeNpcTrade");

	if btnName == nil or btnName == 'right' then
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(4);
		if curWatchADType then
			t_ad_data.exchangeNpcTrade.index = data.index;
			t_ad_data.exchangeNpcTrade.num = data.num;
			t_ad_data.curADCallBack = OnRespWatchADExchangeNpcTrade;

			ClientMgr:reqSdkAD(curWatchADType, id,4)
		end
	end
end

function OnRespWatchADExchangeNpcTrade()
	Log("OnRespWatchADExchangeNpcTrade");
	if t_ad_data.exchangeNpcTrade and next(t_ad_data.exchangeNpcTrade) ~= nil then
		print(t_ad_data.exchangeNpcTrade);
		AccountManager:ad_finish(4);
		CurMainPlayer:npcTrade(1, t_ad_data.exchangeNpcTrade.index, true, t_ad_data.exchangeNpcTrade.num);
		local IitemId = ClientBackpack:getGridItem(t_ad_data.exchangeNpcTrade.index);

		local def = DefMgr:getItemDef(IitemId);
		text = GetS(3595, def.Name, t_ad_data.exchangeNpcTrade.num);

		StatisticsAD('finish', 4, {Name=def.Name, Num=t_ad_data.exchangeNpcTrade.num});
		ShowGameTips(text, 1);
		t_ad_data.exchangeNpcTrade = {};
	end
end

--看广告缩短果实成熟时间
function OnReqWatchADShortenFruitTime(data, btnName)
	print("OnReqWatchADShortenFruitTime", data);
	
	if btnName == nil or btnName == 'right' then
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(5);
		if curWatchADType then
			t_ad_data.fruitInfo.fruitIndex = data.fruitIndex;
			t_ad_data.curADCallBack = OnRespWatchADShortenFruitTime;

			ClientMgr:reqSdkAD(curWatchADType, id, 5)
		end
	end
end

function OnRespWatchADShortenFruitTime()
	Log("OnRespWatchADShortenFruitTime");
	if t_ad_data.fruitInfo and next(t_ad_data.fruitInfo) ~= nil then
		print(t_ad_data.fruitInfo);
		local data = t_ad_data.fruitInfo;
		local ad_info = AccountManager:ad_position_info(5);
		AccountManager:ad_finish(5, data);
		StatisticsAD('finish', 5);
		UpdateOneFruit(data.fruitIndex+1);
		
		t_ad_data.fruitInfo = {};
		FruitInfoRequestChestReqResult();
		local chestInfosNum = HomeChestMgr:getChestInfosNum();
		UpdateAllFruit(chestInfosNum);

		if ad_info and ad_info.extra then
			ShowGameTips( GetS(4974, SecondTransforDesc(ad_info.extra.value)) );
		end
	end
end

--断连房间服务器看广告领取补偿奖励;分两种情况：网络问题和被房主踢出房间
function OnReqWatchADRSConnectLost(data, btnName)
	Log("OnReqWatchADRSConnectLost");
	if btnName == nil or btnName == 'right' then
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(data);
		if curWatchADType then
			getglobal("RSConnectLostFrame"):Hide();	
			t_ad_data.curADCallBack = OnRespWatchADRSConnectLost;

			ClientMgr:reqSdkAD(curWatchADType, id, data);
			if (data == 8) then
				RSConnectLostFrameConfirmBtn_OnClick();
			end
		end
	end
end

function OnRespWatchADRSConnectLost()
	Log("OnRespWatchADRSConnectLost");
	local position = t_ad_data.positionId;
	AccountManager:ad_finish(position);
	StatisticsAD('finish', position);
	getglobal("RSConnectLostFrame"):Hide();	
end

--看广告完成一次分享获得迷你豆
function OnReqWatchADGetMiniBean(data, btnName)
	Log("OnReqWatchADGetMiniBean");

	if btnName == nil or btnName == 'right' then
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(7);
		if curWatchADType then
			t_ad_data.curADCallBack = OnRespWatchADGetMiniBean;

			ClientMgr:reqSdkAD(curWatchADType, id,7)
		end
	end
end

function OnRespWatchADGetMiniBean()
	Log("OnRespWatchADGetMiniBean");
	AccountManager:ad_finish(7);
	StatisticsAD('finish', 7);
	AccountManager:requestShareGiftInfo();
	getglobal("LoadLoopFrame"):Show();
end

--福利界面插屏广告
function OnReqWatchADMarketActivity()
	Log("OnReqWatchADMarketActivity");

	local curWatchADType, id = t_ad_data.getWatchADIDAndType(11);
	if curWatchADType then
		--插屏广告，调用接口算一次曝光
		StatisticsAD('show', 11);
		if AccountManager.ad_show then
			AccountManager:ad_show(11);
		end

		local rewardValue = AccountManager:ad_position_info(11).extra.value
		t_ad_data.curADCallBack = OnRespWatchADMarketActivity;
		ClientMgr:reqSdkAD(curWatchADType, id, 11, rewardValue)
	end 
end

function OnRespWatchADMarketActivity()
	Log("OnRespWatchADMarketActivity");
	AccountManager:ad_finish(11);
end

--活动界面插屏广告
function OnReqWatchADActivityFrame()
	Log("OnReqWatchADActivityFrame");
	local curWatchADType, id = t_ad_data.getWatchADIDAndType(10);
	if curWatchADType then
		--插屏广告，调用接口算一次曝光
		StatisticsAD('show', 10);
		if AccountManager.ad_show then
			AccountManager:ad_show(10);
		end

		local rewardValue = AccountManager:ad_position_info(10).extra.value
		t_ad_data.curADCallBack = OnRespWatchADActivityFrame;
		ClientMgr:reqSdkAD(curWatchADType, id, 10, rewardValue)
	end
end

function OnRespWatchADActivityFrame()
	Log("OnRespWatchADActivityFrame");
	AccountManager:ad_finish(10);
end

--工坊等待下载页面插屏广告
function OnReqWatchADDownMap()
	Log("OnReqWatchADDownMap");

	local curWatchADType, id = t_ad_data.getWatchADIDAndType(12);
	if curWatchADType then
		--插屏广告，调用接口算一次曝光
		StatisticsAD('show', 12);
		if AccountManager.ad_show then
			AccountManager:ad_show(12);
		end

		local rewardValue = AccountManager:ad_position_info(12).extra.value
		t_ad_data.curADCallBack = OnRespWatchADDownMap;
		ClientMgr:reqSdkAD(curWatchADType, id, 12, rewardValue)
	end
end

function OnRespWatchADDownMap()
	Log("OnRespWatchADDownMap");
	AccountManager:ad_finish(12);
end

-- 获取广告相关参数
function getSdkAdInfo()
	Log("getSdkAdInfo")
	if not ClientMgr.getSdkAdvertisementsInfo then return "" end
	if ClientMgr:getApiId() == 36 then
		Log("ClientMgr:getSdkAdvertisementsInfo")
		return ClientMgr:getSdkAdvertisementsInfo(1010, 15);
	elseif IsAndroidBlockark() then
		return ClientMgr:getSdkAdvertisementsInfo(1015, 15);
	end
	return "";
end

-- 广告显示
function SdkAdShow()
	Log("SdkAdShow")
	if not ClientMgr.sdkAdvertisementsShow then return end
	if ClientMgr:getApiId() == 36 then
		Log("ClientMgr:sdkAdvertisementsShow")
		ClientMgr:sdkAdvertisementsShow(1010, 15);
	elseif IsAndroidBlockark() then
		ClientMgr:sdkAdvertisementsShow(1015, 15);
	end
end

-- 广告在lua层被点击
function SdkAdOnClick()
	Log("SdkAdOnClick")
	if not ClientMgr.sdkAdvertisementsOnClick then return end
	if ClientMgr:getApiId() == 36 then
		Log("ClientMgr:sdkAdvertisementsOnClick")
		ClientMgr:sdkAdvertisementsOnClick(1010, 15);
	elseif IsAndroidBlockark() then
		ClientMgr:sdkAdvertisementsOnClick(1015, 15);
	end
end