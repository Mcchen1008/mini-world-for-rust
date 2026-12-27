local ErrorCode = _G.ErrorCode
if not ErrorCode then return end 

_G.t_ErrorCodeToString = {
	[ErrorCode.NETWORK_ERROR] = 771,
	--Êý¾Ý´íÎó 
	[ErrorCode.PRECHECK_ERROR] = 759,
	[ErrorCode.PRECHECK_TYPE_ERROR] = 759,
	[ErrorCode.PRECHECK_OUT_OF_RANGE] = 759,
	[ErrorCode.PRECHECK_ACCOUNT_DEF_NOT_GET] = 759,
	[ErrorCode.PRECHECK_CAN_NOT_GET_CFG_BY_ITEMID] = 759,
	[ErrorCode.PRECHECK_ITEM_NOT_ENOUGH] = 759,
	[ErrorCode.PRECHECK_CFG_NOT_FOUND] = 759,
	[ErrorCode.PRECHECK_UPGRADE_ROLE_GENUIS_LV_NOT_OK] = 759,
	[ErrorCode.PRECHECK_UPGRADE_ROLE_NOT_UNLOCKED] = 759,
	[ErrorCode.PRECHECK_TIME_NOT_VALID] = 759,
	[ErrorCode.PRECHECK_DO_NOT_HAS_THIS_SKIN] = 759,
	[ErrorCode.PRECHECK_UNKNOW_COSTTYPE_OF_ITEMUNLOCKDEF] = 759,
	[ErrorCode.ACCOUNT_RSA_ERROR] = 759,
	[ErrorCode.PRECHECK_NO_DEF_FOUND] = 759,
	

	[ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH] = 456,
	[ErrorCode.PRECHECK_UNLOCKROLEINFO_REACH_MAX] = 3879,
	[ErrorCode.PRECHECK_NO_NEED_TO_UNLOCK] = 3880,
	[ErrorCode.PRECHECK_SKIN_OFF_SELL] = 3881,
	[ErrorCode.PRECHECK_ALREADY_HAS_THIS_SKIN] = 3882,
	[ErrorCode.PRECHECK_SKIN_OUTDATE] = 3883,
	[ErrorCode.PRECHECK_ITEM_IS_ALREADY_UNLOCKED] = 3884,
	[ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH] = 385,
	[ErrorCode.PRECHECK_ITEMINFO_IS_FULL] = 3885,
	[ErrorCode.PRECHECK_ACCOUNT_IS_FREEZED] = 762,
	[ErrorCode.PRECHECK_ACCOUNT_BIND_ALREADY] = 6565,
	[ErrorCode.PRECHECK_APIID_NOT_OK] = 357,

	[ErrorCode.ACCOUNT_ROLE_MODEL_NOT_UNLOCK] = 3886,
	[ErrorCode.ACCOUNT_ROLE_HAS_BEEN_CREATE] = 3887,

	[ErrorCode.ACCOUNT_PASSWD_NOT_OK] = 3115,
    [ErrorCode.PRECHECK_SMS_PHONENUM_HAS_ALREADY_BEAN_BOUND] = 3429,
    [ErrorCode.PRECHECK_SMS_VERIFY_CODE_TIMEOUT] = 3440,
    [ErrorCode.PRECHECK_SMS_PHONENUM_NOT_BOUND] = 3577,
    [ErrorCode.PRECHECK_SMS_VERIFY_CODE_MISMATCH] = 3421,
    [ErrorCode.PRECHECK_EMAIL_NOT_BOUND] = 6088,
    [ErrorCode.PRECHECK_EMAIL_HAS_ALREADY_BEAN_BOUND] = 3429,
    [ErrorCode.PRECHECK_EMAIL_VERIFY_CODE_TIMEOUT] = 3440,
    [ErrorCode.PRECHECK_EMAIL_VERIFY_CODE_MISMATCH] = 6089,
	
	[ErrorCode.PRECHECK_WATER_SELF_REACH_LIMIT] = 3308,
	[ErrorCode.PRECHECK_SHARE_GIFT_REACH_DAYMAX] = 756,
	[ErrorCode.PRECHECK_SHARE_GIFT_REACH_WEEKMAX] = 757,

	[ErrorCode.PRECHECK_UNLOCKRIDERINFO_REACH_MAX or 'none'] = 7310,
	[ErrorCode.PRECHECK_UNLOCKROLEINFO_REACH_MAX or 'none'] = 7311,
	[ErrorCode.PRECHECK_SKIN_REACH_MAX or 'none'] = 7312,
	--[ErrorCode.PRECHECK_UNLOCKMAPINFO_REACH_MAX] = 7313,

	[ErrorCode.ACCOUNT_NICK_DUPLICATE] = 46,

	[ErrorCode.TIMEOUT] = 3752,


	[ErrorCode.CDKEY_NOT_EXSIT or 'none'] = 4908,
	[ErrorCode.CDKEY_APIID_NOT_OK or 'none'] = 4909,
	[ErrorCode.CDKEY_CLTVERSION_NOT_OK or 'none'] = 4910,
	[ErrorCode.CDKEY_USE_REACH_LIMIT or 'none'] = 4911,
	[ErrorCode.CDKEY_OUTOF_DATE or 'none'] = 4912,
	[ErrorCode.CDKEY_REACH_LIMIT_GROUP or 'none'] = 4911,

	[ErrorCode.GIFT_OUTOF_DATE or 'none'] =4913,
	[ErrorCode.GIFT_REACH_LIMIT_PERDAY_PERUIN or 'none'] = 4914,
	[ErrorCode.GIFT_REACH_LIMIT_TOTAL_PERUIN or 'none'] = 4915,
	[ErrorCode.GIFT_REACH_LIMIT_PERDAY or 'none'] = 4916,
	[ErrorCode.GIFT_REACH_LIMIT_TOTAL or 'none'] =4917,
	[ErrorCode.GIFT_APIID_NOT_OK or 'none'] = 4918,
	[ErrorCode.GIFT_CLTVERSION_NOT_OK or 'none'] = 4919,

	[ErrorCode.CDKEY_REACH_LIMIT_PERDAY_PERUIN or 'none'] = 4920,
	[ErrorCode.CDKEY_REACH_LIMIT_TOTAL_PERUIN or 'none'] = 4921,
	[ErrorCode.CDKEY_REACH_LIMIT_PERDAY or 'none'] =4922,
	[ErrorCode.CDKEY_REACH_LIMIT_TOTAL or 'none'] = 4923,

	[ErrorCode.PRECHECK_INVALID_CDKEY or 'none'] = 4924,
	[ErrorCode.PRECHECK_CDKEY_ALREADY_BE_USED or 'none'] = 4925,
	[ErrorCode.PRECHECK_APIID_MISMATCH or 'none'] =4926,
	[ErrorCode.PRECHECK_CDKEY_REACH_MAX or 'none'] = 4927,

	[ErrorCode.PRECHECK_IDCARD_NOT_VALID or 'none'] = 4993,
	[ErrorCode.PRECHECK_IDCARD_NAME_NOT_VALID or 'none'] = 4992,
	[ErrorCode.PRECHECK_IDCARD_AUTH_REACH_MAX_PER_USER or 'none'] = 5998,
	[ErrorCode.PRECHECK_IDCARD_AUTH_REACH_MAX or 'none'] = 5999,
	[ErrorCode.IDCARD_NOT_VALID or 'none'] = 5997,
	[ErrorCode.IDCARD_AUTH_FAILED or 'none'] = 5996,
	[ErrorCode.ACCOUNT_UIN_NOT_EXIST or 'none'] = 1109,
	[ErrorCode.PRECHECK_ACCOUNT_IS_WRITTEN_OFF or 'none'] = 9219,
}

setmetatable(t_ErrorCodeToString, {__index = function (t, k) 
    if k == nil   then print('k is nil ', debug.traceback()) end 
    return '@ErrorCode'..k 
end })
--setmetatable(t_ErrorCodeToString, {__index = function (t, k) return 282 end })
