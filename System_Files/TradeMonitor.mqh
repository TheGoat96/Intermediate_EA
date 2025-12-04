//+------------------------------------------------------------------+
//|                                                 TradeMonitor.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Processing changes in trade and history
//+------------------------------------------------------------------+
void ProcessTrades()
  {
   endTradeHistory = TimeCurrent();

//--- load history
   bool selected = HistorySelect(startTradeHistory, endTradeHistory);
   if(!selected)
      return;

//--- get current values
   const int currentOrders = OrdersTotal();
   const int currentPositions = PositionsTotal();
   const int currentDeals = HistoryDealsTotal();
   const int currentHistoryOrders = HistoryOrdersTotal();



//--- check whether the number of active orders has been changed
   if(currentOrders != globalOrders)
     {
      globalOrders = currentOrders;
      lastOrderOpened();
      checkMaxAccountExposure();
     }

//--- change in the number of open positions
   if(currentPositions != globalPositions)
     {
      globalPositions = currentPositions;
      checkMaxAccountExposure();
      lastPositionOpened();
     }

//--- change in the number of deals in the trade history cache
   if(currentDeals != globalDeals)
     {
      globalDeals = currentDeals;
      lastClosedDeal();
     }

//--- change in the number of history orders in the trade history cache
   if(currentHistoryOrders != globalHistoryOrders)
     {
      globalHistoryOrders = currentHistoryOrders;
      monitorDailyBalance();
     }

   CheckStartDateInTradeHistory();
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//|  Changing start date for the request of trade history            |
//+------------------------------------------------------------------+
void CheckStartDateInTradeHistory()
  {
   const datetime currentStart = TimeCurrent() - InpTradeHistoryDays * PeriodSeconds(PERIOD_D1);

   if(currentStart - startTradeHistory > PeriodSeconds(PERIOD_D1))
     {
      //--- we need to correct the date of start of history loaded in the cache
      startTradeHistory = currentStart;

      HistorySelect(startTradeHistory, endTradeHistory);

      globalHistoryOrders = HistoryOrdersTotal();
      globalDeals = HistoryDealsTotal();
     }

  }
//+------------------------------------------------------------------+



//+------------------------------------------------------------------+
//| Check the last order opened
//+------------------------------------------------------------------+
void lastOrderOpened()
  {
   const ulong lastTicket = trade.ResultOrder();
   const ulong orderTicket = OrderSelect(lastTicket);

   if(orderTicket)
     {
      const string orderSymbol = OrderGetString(ORDER_SYMBOL);
      const string orderComment = OrderGetString(ORDER_COMMENT);
      const string orderType = EnumToString((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE));
      const double orderEntry = OrderGetDouble(ORDER_PRICE_OPEN);
      const double orderStopLoss = OrderGetDouble(ORDER_SL);
      const double orderTakeProfit = OrderGetDouble(ORDER_TP);
      const double orderVolume = OrderGetDouble(ORDER_VOLUME_INITIAL);
      const string orderTime = TimeToString(OrderGetInteger(ORDER_TIME_SETUP), TIME_DATE | TIME_MINUTES | TIME_SECONDS);
      const long orderMagicNumber = OrderGetInteger(ORDER_MAGIC);


      if(orderSymbol == eaSymbol && orderMagicNumber == magicNumber)
        {
         // Check symbol order max on the opening of every order
         checkSymbolOrdersMaxed();
        }

     }

  }
//+------------------------------------------------------------------+



//+------------------------------------------------------------------+
//| Check the last position opened
//+------------------------------------------------------------------+
void lastPositionOpened()
  {

   const ulong lastTicket = getLastOpenPosition();

   if(lastTicket == 0)
      return;

   if(PositionSelectByTicket(lastTicket))
     {
      const string positionSymbol = PositionGetString(POSITION_SYMBOL);
      const string positionComment = PositionGetString(POSITION_COMMENT);
      const string positionType = EnumToString((ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE));
      const long positionTypeInt = PositionGetInteger(POSITION_TYPE);
      const double positionEntry = NormalizeDouble(PositionGetDouble(POSITION_PRICE_OPEN), symbolDigits);
      const double positionStopLoss = PositionGetDouble(POSITION_SL);
      const double positionTakeProfit = PositionGetDouble(POSITION_TP);
      const double positionVolume = PositionGetDouble(POSITION_VOLUME);
      const long positionMagicNumber = PositionGetInteger(POSITION_MAGIC);
      const double positionProfit = PositionGetDouble(POSITION_PROFIT);
      const string positionTime = TimeToString(PositionGetInteger(POSITION_TIME), TIME_DATE | TIME_MINUTES | TIME_SECONDS);
      const long positionTimeSec = PositionGetInteger(POSITION_TIME);

      if(positionSymbol == eaSymbol && positionMagicNumber == magicNumber)
        {

         // Check symbol position max on the opening of every position
         checkSymbolPositionsMaxed();
         // Check symbol order max on the opening of every position
         checkSymbolOrdersMaxed();
         // Set this positions data
         setActivePositionData(positionSymbol, lastTicket, positionTypeInt, positionEntry, positionStopLoss,
                               positionTakeProfit, positionVolume, positionMagicNumber,
                               positionTimeSec, positionComment, positionProfit);

        }

     }


  }


//+------------------------------------------------------------------+
//| Check the last deal position closing
//+------------------------------------------------------------------+
void lastClosedDeal()
  {

   const uint totalNumberOfDeals = globalDeals;
   const ulong deal_ticket = HistoryDealGetTicket(totalNumberOfDeals - 1);

   if(deal_ticket > 0
      && HistoryDealGetInteger(deal_ticket, DEAL_ENTRY) == 1)
     {
      ENUM_ORDER_STATE state = (ENUM_ORDER_STATE)HistoryOrderGetInteger(deal_ticket, ORDER_STATE);
      const double dealProfit = HistoryDealGetDouble(deal_ticket, DEAL_PROFIT);
      const double dealPrice = HistoryDealGetDouble(deal_ticket, DEAL_PRICE);
      const double dealStopLoss = HistoryDealGetDouble(deal_ticket, DEAL_SL);
      const double dealTakeProfit = HistoryDealGetDouble(deal_ticket, DEAL_TP);
      const double dealVolume = HistoryDealGetDouble(deal_ticket, DEAL_VOLUME);
      const string dealSymbol = HistoryDealGetString(deal_ticket, DEAL_SYMBOL);
      const long dealTime = HistoryDealGetInteger(deal_ticket, DEAL_TIME);
      const string dealComment = HistoryDealGetString(deal_ticket, DEAL_COMMENT);
      const ENUM_DEAL_ENTRY dealEntryType = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(deal_ticket, DEAL_ENTRY);
      const ENUM_DEAL_TYPE dealType = (ENUM_DEAL_TYPE)HistoryDealGetInteger(deal_ticket, DEAL_TYPE);
      const string dealApiType = EnumToString((ENUM_DEAL_TYPE)HistoryDealGetInteger(deal_ticket, DEAL_TYPE));
      const string dealReason = EnumToString((ENUM_DEAL_REASON)HistoryDealGetInteger(deal_ticket, DEAL_REASON));
      const long dealMagicNumber = HistoryDealGetInteger(deal_ticket, DEAL_MAGIC);

      const long dealPositionId = HistoryDealGetInteger(deal_ticket, DEAL_POSITION_ID);

      if(dealEntryType == 1 && dealSymbol == eaSymbol && dealMagicNumber == magicNumber)
        {

         EaPosition* currentEaPosition = eaPositions.At(0);

         // Check symbol position max on the closing of every position
         checkSymbolPositionsMaxed();
         // Check symbol order max on the closing of every position
         checkSymbolOrdersMaxed();

         const bool dealPartialTaken = currentEaPosition.partialTaken;
         const double spreadDistance = getSpreadDistance();

         if(dealPartialTaken && dealProfit > 0
            && !priceDistanceInRange(dealTakeProfit, dealPrice, spreadDistance)
            && !priceDistanceInRange(dealStopLoss, dealPrice, spreadDistance))
           {
            return;
           }

         // Set data for closing position
         setPreviousPositionData(dealStopLoss, dealTakeProfit, dealVolume, dealProfit, dealTime);
        }
     }


  }


//+------------------------------------------------------------------+
//| Get the last position opened on current symbol
//+------------------------------------------------------------------+
ulong getLastOpenPosition()
  {
   const int totalNumberOfPositions = globalPositions;

   if(totalNumberOfPositions == 0)
      return 0;

   for(int i = totalNumberOfPositions - 1; i >= 0; i--)
     {

      ulong ticket = PositionGetTicket(i);
      if(ticket > 0)
        {
         const string currentSymbol = PositionGetString(POSITION_SYMBOL);
         const long positionMagicNumber = PositionGetInteger(POSITION_MAGIC);

         if(currentSymbol == eaSymbol && positionMagicNumber == magicNumber)
            return ticket;
         else
            return 0;
        }
      else
         return 0;
     }

   return 0;

  }
//+------------------------------------------------------------------+
