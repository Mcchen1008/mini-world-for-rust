--声明
local ShopCustomSkinSaveModel = Class("ShopCustomSkinSaveModel",ClassList["UIBaseModel"])

--创建
function ShopCustomSkinSaveModel:Create(param)
	return ClassList["ShopCustomSkinSaveModel"].new(param)
end

--初始化
function ShopCustomSkinSaveModel:Init()
	self.data.skinParts = {}
	self.data.curPartIndex = nil 
end

--皮肤部件列表分组
function ShopCustomSkinSaveModel:SkinPartsGrouped()
	local tryOnSkinParts = self:GetIncomingParam().tryOnSkinParts
	self.data.skinParts = {}
	self.data.skinParts[1] = {}
	self.data.skinParts[2] = {}
	for k,v in pairs(tryOnSkinParts) do 
		if not GetInst("ShopDataManager"):IsBasePart(v.ModelID) then
			if v.ownedTime == 0 then 
				--未拥有
				table.insert(self.data.skinParts[1],v)
			else
				--已拥有
				if GetInst("ShopDataManager"):GetSkinPartIsPassLimitTime(v.ModelID) == 0 then
					table.insert(self.data.skinParts[2],v)
				else
					table.insert(self.data.skinParts[1],v)
				end 
			end 
		end 
	end 
end

--获取分组后的皮肤部件列表
function ShopCustomSkinSaveModel:GetSkinParts()
	return self.data.skinParts
end

--清除未拥有的部件列表
function ShopCustomSkinSaveModel:ClearUnOwnedSkinParts()
	self.data.skinParts[1] = {}
end

--设置当前部件索引
function ShopCustomSkinSaveModel:SetCurPartIndex(curPartIndex)
	self.data.curPartIndex = curPartIndex
end

--获取当前部件索引
function ShopCustomSkinSaveModel:GetCurPartIndex()
	return self.data.curPartIndex
end

--删除部件数据
function ShopCustomSkinSaveModel:DeleteSkinPart(partIndex)
	table.remove(self.data.skinParts[1],partIndex)
end