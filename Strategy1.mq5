//+------------------------------------------------------------------+
//|                                                    Strategy1.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Includes
//+------------------------------------------------------------------+
#include <Arrays\ArrayObj.mqh>
#include <Object.mqh>
#include <Trade\Trade.mqh>


//+------------------------------------------------------------------+
//| mqh Dependencies
//+------------------------------------------------------------------+
#include "System_Files\GlobalModels.mqh"
#include "System_Files\Grid\GridLayout.mqh"
#include "System_Files\Utility.mqh"
#include "System_Files\BarUtility.mqh"
#include "System_Files\Orders.mqh"
#include "System_Files\Positions.mqh"
#include "System_Files\TradeMonitor.mqh"
#include "System_Files\AccountMonitor.mqh"

// -----  Strategy Dependencies
#include "Strategy1\Strategy1_Entry.mqh"


//+------------------------------------------------------------------+
//| Global Variables
//+------------------------------------------------------------------+
const string eaName = "Strategy1";
const string eaSymbol = Symbol();
const int symbolDigits = (int)SymbolInfoInteger(eaSymbol,SYMBOL_DIGITS);

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {

   EventSetTimer(InpEvenTimerInterval);

#ifdef Grid_Included
   initGridLines(false);
   setLineFactors();
   gridDefaultTP_Range = setOrderGridTP();
#endif

   loadTradeHistory();

   accountStartingBalance = setAccountStartingBalance();

   calculateCustomMagicNumber();

   return(INIT_SUCCEEDED);
  }
//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
//--- destroy timer
   EventKillTimer();

  }
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {

   if(!checkTradingAllowed())
      return;

   static datetime barTimeMinute = 0;
   datetime thisBarTimeMinute = iTime(eaSymbol, PERIOD_M1, 0);

   static datetime barTimeLTF = 0;
   datetime thisBarTimeLTF = iTime(eaSymbol, InpLower_Timeframe, 0);

   static datetime barTimeHTF = 0;
   datetime thisBarTimeHTF = iTime(eaSymbol, InpHigher_Timeframe, 0);

   static datetime barTimeDTF = 0;
   datetime thisBarTimeDTF = iTime(eaSymbol, PERIOD_D1, 0);

// Monitor positions that belong to this symbol
   if(globalSymbolPositionCount > 0)
      monitorOpenPositions();

   if(InpEvenTimerInterval == 0)
     {
      // Check something every tick
     }


// Things to check every minute
   if(barTimeMinute != thisBarTimeMinute)
     {
      institutionalLinesRange(getCurrentPrice());
      barTimeMinute = thisBarTimeMinute;
     }


// Things to check every lower time frame bar
   if(barTimeLTF != thisBarTimeLTF)
     {
      checkTradingDailyTimes();
      checkMaxAccountExposure();
      barTimeLTF = thisBarTimeLTF;
     }

// Things to check every higher time frame bar
   if(barTimeHTF != thisBarTimeHTF)
     {
      // closePendingOrders(true, true);
      // closePositions(true, true);
      checkMaxAccountExposure();
      barTimeHTF = thisBarTimeHTF;
     }

// Things to check every day
   if(barTimeDTF != thisBarTimeDTF)
     {

      // Sample trade entry
      enterTrade();

      dailyAccountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
      checkTradingDays();
      monitorAccountPL();
      monitorDailyBalance();
      accountDailyProfitTargetHit = false;
      checkFridayClose();
      barTimeDTF = thisBarTimeDTF;
     }

  }
//+------------------------------------------------------------------+
//| Timer function                                                   |
//+------------------------------------------------------------------+
void OnTimer()
  {
   if(InpEvenTimerInterval != 0)
     {
      // Check something during pre-set time interval
     }

  }
//+------------------------------------------------------------------+
//| Trade function                                                   |
//+------------------------------------------------------------------+
void OnTrade()
  {
   if(historyStarted)
      ProcessTrades();
   else
      InitHistory();
  }
//+------------------------------------------------------------------+



//+------------------------------------------------------------------+
