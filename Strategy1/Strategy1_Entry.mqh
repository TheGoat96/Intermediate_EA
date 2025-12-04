//+------------------------------------------------------------------+
//|                                              Strategy1_Entry.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Strategy1 trade entry function                                               |
//+------------------------------------------------------------------+
void enterTrade()
  {


   if(globalSymbolOrderCount > 0)
      closePendingOrders(true, true);
   //Make sure there are no violations on the account
   if(!hasTradingViolations())
     {
      bool sampleIsBuy = true;
      double sampleEntry = getCeilFloorGridPrice(true, getCurrentPrice());
      double sampleTP = sampleIsBuy ? sampleEntry + gridDefaultTP_Range : sampleEntry - gridDefaultTP_Range;
      double sampleSL = sampleIsBuy ? sampleEntry - (gridDefaultTP_Range / InpRisk_rewardRatio)
                        : sampleEntry + (gridDefaultTP_Range / InpRisk_rewardRatio);

      string sampleComment = "Test Trade";
      if(!globalSymbolOrdersMaxed && !globalSymbolPositionsMaxed)
         checkOrderSetup(sampleIsBuy, sampleEntry, sampleSL, sampleTP, sampleComment);

     }

  }
//+------------------------------------------------------------------+
