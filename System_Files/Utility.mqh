//+------------------------------------------------------------------+
//|                                                      Utility.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Check that terminal is connected and automated trading is allowed and on
//+------------------------------------------------------------------+
bool checkTradingAllowed()
  {
   return (TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && TerminalInfoInteger(TERMINAL_CONNECTED));
  }
//+------------------------------------------------------------------+


//--- General Price Functions

//+------------------------------------------------------------------+
//| Get the current price
//+------------------------------------------------------------------+
double getCurrentPrice()
  {
   MqlTick lastTick;
   SymbolInfoTick(eaSymbol, lastTick);
   return lastTick.last;
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Get the current bid price
//+------------------------------------------------------------------+
double getBidPrice()
  {
   MqlTick lastTick;
   SymbolInfoTick(eaSymbol, lastTick);
   return lastTick.bid;
  }

//+------------------------------------------------------------------+
//| Get the current ask price
//+------------------------------------------------------------------+
double getAskPrice()
  {
   MqlTick lastTick;
   SymbolInfoTick(eaSymbol, lastTick);
   return lastTick.ask;
  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Get the current spread distance for pricing
//+------------------------------------------------------------------+
double getSpreadDistance()
  {
   const double currentBid = NormalizeDouble(getBidPrice(), symbolDigits);
   const double currentAsk = NormalizeDouble(getAskPrice(), symbolDigits);
   return NormalizeDouble(MathAbs(currentBid - currentAsk), symbolDigits);
  }

//+------------------------------------------------------------------+
//| Check if a give price point is close to or touch another price point
//+------------------------------------------------------------------+
bool priceDistanceInRange(double anchorPricePoint, double otherPricePoint, double rangeFactor)
  {

   const double difInPoints = MathAbs(anchorPricePoint - otherPricePoint);
   return difInPoints <= rangeFactor;
  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Set the proper lot normalize number
//+------------------------------------------------------------------+
int setLotNormalization()
  {
   const double minVolume = SymbolInfoDouble(eaSymbol, SYMBOL_VOLUME_MIN);
   int digits = 0;
   double points = 1;

   while(MathRound(minVolume * points) / points != minVolume)
     {
      points = MathPow(10, ++digits);
     }
   return digits;
  }
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
