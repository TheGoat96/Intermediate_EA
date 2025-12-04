//+------------------------------------------------------------------+
//|                                                       Orders.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+

CTrade trade;

enum OrderGridTPLevels
  {
   gridLevel1 = 1, // .75 Grid Zone TP
   gridLevel2 = 2, // 1 Grid Zone TP
   gridLevel3 = 3, // 1.50 Grid Zone TP
   gridLevel4 = 4, // 2 Grid Zone TP
  };


//+------------------------------------------------------------------+
//| Orders Inputs
//+------------------------------------------------------------------+
input group "  Risk Management  "
input bool InpUseMinVolume = false; // Use Min. Volume Per Trade
input bool InpUseRiskAmount = true; // Risk % Amount Not $ Amount
input double InpRisk_amount = .33; // Risk % / Per Trade
input double InpDollar_amount = 5.00; // Risk $ / Per Trade
input int InpOrdersAllowedPerSymbol = 1; // Number Open Orders Per Symbol
input double InpRisk_rewardRatio = 1.25; // Reward Ratio (1 : Input )
#ifdef Grid_Included
input OrderGridTPLevels InpGridOrder_TP_Size = 2; // Set Order Take Profit Grid Size
#endif
//+------------------------------------------------------------------+
//| Orders global variables
//+------------------------------------------------------------------+
double risk_percentage = InpRisk_amount / 100;
int lotNormalizationSize = setLotNormalization();
double gridDefaultTP_Range;





//+------------------------------------------------------------------+
//|Prepare for order set up.
//+------------------------------------------------------------------+
bool checkOrderSetup(bool isBuyOrder, double price, double stopLossPrice, double takeProfit = 0.0, string tradeCondition = "")
  {

   const double orderEntry = NormalizeDouble(price, symbolDigits);
   const double orderStopLoss = NormalizeDouble(stopLossPrice, symbolDigits);
   const double orderTakeProfit = takeProfit != 0 ? NormalizeDouble(takeProfit, symbolDigits)
                                  : NormalizeDouble(setOrderTakeProfit(isBuyOrder, orderEntry, orderStopLoss),symbolDigits);

   bool orderRequest = enterOrderSetup(isBuyOrder, orderEntry, orderStopLoss, orderTakeProfit, tradeCondition);

   if(orderRequest)
     {
      globalSymbolOrdersMaxed = true;
      return true;
     }
   else
      return false;
  }

//+------------------------------------------------------------------+
//| Enter order Set up
//+------------------------------------------------------------------+
bool enterOrderSetup(bool isBuyOrder, double price, double stopLossPrice, double takeProfit, string tradeCondition = "")
  {

// If the spreads are to wide we wont set the order
   if(spreadToWide())
      return false;

   const double currentBid = getBidPrice();
   const double currentAsk = getAskPrice();

   const double orderVolume = getLotSize(price, stopLossPrice, takeProfit, tradeCondition);

   if(isBuyOrder)
     {
      if(currentAsk > price)
        {
         trade.SetExpertMagicNumber(magicNumber);
         return trade.BuyLimit(orderVolume, price, eaSymbol, stopLossPrice, takeProfit, ORDER_TIME_GTC, 0, tradeCondition);   // "BuyLimit";
        }
      else
        {
         trade.SetExpertMagicNumber(magicNumber);
         return trade.BuyStop(orderVolume, price, eaSymbol, stopLossPrice, takeProfit, ORDER_TIME_GTC, 0, tradeCondition);  // "BuyStop";
        }
     }
   else
     {
      if(currentBid > price)
        {
         trade.SetExpertMagicNumber(magicNumber);
         return trade.SellStop(orderVolume, price, eaSymbol, stopLossPrice, takeProfit, ORDER_TIME_GTC, 0, tradeCondition);  // "SellStop";
        }
      else
        {
         trade.SetExpertMagicNumber(magicNumber);
         return trade.SellLimit(orderVolume, price, eaSymbol, stopLossPrice, takeProfit, ORDER_TIME_GTC, 0, tradeCondition);  // "SellLimit";
        }
     }

  }



//+------------------------------------------------------------------+
//| Check the spread is not to wide to take the order
//+------------------------------------------------------------------+
bool spreadToWide()
  {

   bool spreadIsToWide;
   const double spreadDistance = getSpreadDistance();
   const long currentSpread = SymbolInfoInteger(eaSymbol, SYMBOL_SPREAD);

#ifdef Grid_Included
   if(spreadDistance > smallestLineFactor)
      return spreadIsToWide = true;
   else
      return spreadIsToWide = false;
#else

   if(currentSpread > 100)
      return spreadIsToWide = true;
   else
      return spreadIsToWide = false;
#endif

  }

//+------------------------------------------------------------------+
//| Calculate lots size for an order
//+------------------------------------------------------------------+
double getLotSize(double entry, double stop, double takeProfit, string tradeCondition = "")
  {

   double riskLots;
   double dollarRiskAmount;
   double moneyLotStep = 0;
   const double accBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   const double minVolume = SymbolInfoDouble(eaSymbol, SYMBOL_VOLUME_MIN);
   const double maxVolume = SymbolInfoDouble(eaSymbol, SYMBOL_VOLUME_MAX);
   const double volumeStep = SymbolInfoDouble(eaSymbol, SYMBOL_VOLUME_STEP);
   const string symbolSector = SymbolInfoString(eaSymbol, SYMBOL_SECTOR_NAME);
   const double tickSize = SymbolInfoDouble(eaSymbol, SYMBOL_TRADE_TICK_SIZE);
   const double tickValue = SymbolInfoDouble(eaSymbol, SYMBOL_TRADE_TICK_VALUE);
   const double maxLossInPoints = MathAbs(entry - stop);

// Check to use risk amount or dollar amount per trade
   if(InpUseRiskAmount)
      dollarRiskAmount = accBalance * risk_percentage;
   else
     {
      if(InpDollar_amount < 5)
         return minVolume;
      else
         dollarRiskAmount = InpDollar_amount;
     }

   if(tickSize == 0 || tickValue == 0 || volumeStep == 0)
      return minVolume;

   moneyLotStep = (maxLossInPoints / tickSize) * tickValue * volumeStep;

   if(moneyLotStep == 0)
      return minVolume;

   riskLots = NormalizeDouble(dollarRiskAmount / moneyLotStep * volumeStep, lotNormalizationSize);

   if(riskLots < minVolume || InpUseMinVolume)
      return NormalizeDouble(minVolume, lotNormalizationSize);
   else
      if(riskLots > maxVolume)
         return maxVolume;
      else
         return riskLots;

  }

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Set the take profit price for new order if not already set
//+------------------------------------------------------------------+
double setOrderTakeProfit(bool isBuyOrder, double entryPrice, double stopLoss)
  {
   const double stopLossDistance = MathAbs(stopLoss - entryPrice);
   return isBuyOrder ? entryPrice + (stopLossDistance * InpRisk_rewardRatio)
          : entryPrice - (stopLossDistance * InpRisk_rewardRatio);
  }


//+------------------------------------------------------------------+
//| Set the default TP range for each trade when using grid
//+------------------------------------------------------------------+
#ifdef Grid_Included
double setOrderGridTP()
  {
   switch(InpGridOrder_TP_Size)
     {
      case 1:
         return InpGridSpacing == 1 ? (grid25LineFactor - grid10LineFactor)
                : InpGridSpacing == 2 ? (grid20LineFactor + grid20LineFactor)
                : grid50LineFactor; // Take Profit range will be 1/3 zone or 2/3 of a zone
         break;
      case 2 :
         return singleZoneFactor; // Take Profit range will be 1 zone
         break;
      case 3 :
         return InpGridSpacing == 1 ? (grid25LineFactor + (grid25LineFactor / 2))
                : InpGridSpacing == 2 ? (grid50LineFactor + (grid50LineFactor / 2))
                : (singleZoneFactor + (singleZoneFactor / 2)); // Take Profit range will be  1 and 1/2 zone (70)
         break;
      case 4 :
         return singleZoneFactor * 2; // Take Profit range will be 2 zones
         break;
      default:
         return singleZoneFactor; // Take Profit range will be 1 zone
         break;
     }

  }

#endif

//+------------------------------------------------------------------+
//| Check limit for open orders per symbol
//+------------------------------------------------------------------+
void checkSymbolOrdersMaxed()
  {
   const int openOrdersAllowedPerSymbol = InpOrdersAllowedPerSymbol == 0 ? 1 : InpOrdersAllowedPerSymbol;
   const int numOpenOrdersThisSymbol = checkNumberOrdersBySymbol();

   if(numOpenOrdersThisSymbol >= openOrdersAllowedPerSymbol)
     {
      globalSymbolOrdersMaxed = true;
      return;
     }
   else
      if(numOpenOrdersThisSymbol < openOrdersAllowedPerSymbol)
        {
         globalSymbolOrdersMaxed = false;
         return;
        }

   globalSymbolOrdersMaxed = false;

  }


//+------------------------------------------------------------------+
//| Check the number of open orders by symbol
//+------------------------------------------------------------------+
int checkNumberOrdersBySymbol()
  {

   string orderSymbol = "";

   const int totalNumberOfOrders = globalOrders;

   long orderMagicNumber;

   int currentSymbolOrderCount = 0;

   if(totalNumberOfOrders == 0)
     {
      globalSymbolOrderCount = currentSymbolOrderCount;
      return 0;
     }

   for(int i = totalNumberOfOrders - 1; i >= 0; i--)
     {

      ulong orderTicket = OrderGetTicket(i);

      if(orderTicket > 0)
        {
         orderSymbol = OrderGetString(ORDER_SYMBOL);
         orderMagicNumber = OrderGetInteger(ORDER_MAGIC);

         if(orderSymbol == eaSymbol && orderMagicNumber == magicNumber)
            currentSymbolOrderCount++;

        }

     }

   globalSymbolOrderCount = currentSymbolOrderCount;
   return currentSymbolOrderCount;

  }


//+------------------------------------------------------------------+
//| Close all or any order type
//+------------------------------------------------------------------+
void closePendingOrders(bool closeAll, bool closeSellOnly)
  {

   for(int i = globalOrders - 1; i >= 0; i--)
     {
      const ulong orderTicket = OrderGetTicket(i);

      if(orderTicket > 0)
        {
         const string currentSymbol = OrderGetString(ORDER_SYMBOL);
         const int orderType = (int)OrderGetInteger(ORDER_TYPE);
         const long orderMagicNumber = OrderGetInteger(ORDER_MAGIC);

         if(currentSymbol == eaSymbol && orderMagicNumber == magicNumber)
           {


            switch(orderType)
              {
               //Close pending sell orders
               case ORDER_TYPE_SELL_LIMIT :
               case ORDER_TYPE_SELL_STOP :
                  if(closeAll || closeSellOnly)
                    {
                     if(trade.OrderDelete(orderTicket))
                       {
                        globalSymbolOrdersMaxed = false;
                        checkSymbolOrdersMaxed();
                       }
                    }

                  break;
               //Close pending buys orders
               case ORDER_TYPE_BUY_LIMIT :
               case ORDER_TYPE_BUY_STOP :
                  if(closeAll || !closeSellOnly)
                    {
                     if(trade.OrderDelete(orderTicket))
                       {
                        globalSymbolOrdersMaxed = false;
                        checkSymbolOrdersMaxed();
                       }
                    }

                  break;
              }

           }


        }

     } // End for loop

  }















































//+------------------------------------------------------------------+
