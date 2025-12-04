//+------------------------------------------------------------------+
//|                                                   BarUtility.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//|  Retrieve time data for any given bar
//+------------------------------------------------------------------+
long getBarTime(int barNumber, ENUM_TIMEFRAMES manualTimeFrame)
  {
   return (long)iTime(eaSymbol, manualTimeFrame, barNumber);
  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Find index of a bar using time in seconds
//+------------------------------------------------------------------+
int findBarIndexByTime(long targetTime, ENUM_TIMEFRAMES manualTimeFrame)
  {
   int barIndexNumber = iBarShift(eaSymbol, manualTimeFrame, targetTime, true);
   return barIndexNumber;
  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Retrieve price data for any given bar
//+------------------------------------------------------------------+
double getBarValue(int candlePosition, int barNumber, ENUM_TIMEFRAMES manualTimeFrame)
  {

   double candleData;

   switch(candlePosition)
     {
      case 1 :
         candleData = iHigh(eaSymbol, manualTimeFrame, barNumber);
         break;
      case 2 :
         candleData = iLow(eaSymbol, manualTimeFrame, barNumber);
         break;
      case 3 :
         candleData = iOpen(eaSymbol, manualTimeFrame, barNumber);
         break;
      case 4 :
         candleData = iClose(eaSymbol, manualTimeFrame, barNumber);
         break;
      default:
         candleData = iOpen(eaSymbol, manualTimeFrame, barNumber);
         break;
     }

   return candleData;

  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Check if a given bar bearish or bullish
//+------------------------------------------------------------------+
bool isBarBearish(int barNumber, ENUM_TIMEFRAMES manualTimeFrame)
  {
   return (getBarValue(3, barNumber, manualTimeFrame) > getBarValue(4, barNumber, manualTimeFrame));
  }
//+------------------------------------------------------------------+
