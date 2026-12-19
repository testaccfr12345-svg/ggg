local MarketplaceService=game:GetService("MarketplaceService")
MarketplaceService.ProcessReceipt=function()
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
