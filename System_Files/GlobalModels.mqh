//+------------------------------------------------------------------+
//|                                                 GlobalModels.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//|  Input ENUMS
//+------------------------------------------------------------------+
enum TimeInterval
  {
   ti0 = 0, // onTick
   ti1 = 1, // 1 second
   ti5 = 5, // 5 seconds
   ti10 = 10, // 10 seconds
   ti15 = 15, // 15 seconds
   ti30 = 30, // 30 seconds
  };

//+------------------------------------------------------------------+
//|  Global Inputs
//+------------------------------------------------------------------+

input group " TimeFrame And Intervals "
input ENUM_TIMEFRAMES InpHigher_Timeframe = PERIOD_H1; // Higher Time Frame
input ENUM_TIMEFRAMES InpLower_Timeframe = PERIOD_M15; // Lower Time Frame
input TimeInterval InpEvenTimerInterval = 1; // Ontick Time interval