//+------------------------------------------------------------------+
//|                                               AccountMonitor.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+



//+------------------------------------------------------------------+
//| Account Inputs
//+------------------------------------------------------------------+
input group "  Money Management  "
input double InpAccount_StartingBalance = 0.0; // Set Account Starting Balance
input bool InpAccountBalanceProtection = true; // Use Account Balance Protection
input double InpAccount_BalanceLossAmount = 0.0; // Set Account Max Loss Amount
input double InpMaxAccountExposurePercentage = 0.0; // Set Max Account % Exposure For Open Trades
input double InpAccount_ProfitTarget = 0.0; // Set Account Profit Goal Amount
input bool InpDaily_EquityProtection = true; // Use Daily Equity Protection
input double InpDaily_EqtyProfitAmount = 0.0; // Set Daily Equity Profit % Goal
input double InpDaily_EqtyLossAmount = 3; // Daily Equity % Loss Threshold

input group "  TradeDay Settings  "
input bool InpTradeOnMonday = true; // Trade on Monday
input bool InpTradeOnTuesday = true; // Trade on Tuesday
input bool InpTradeOnWednesday = true; // Trade on Wednesday
input bool InpTradeOnThursday = true; // Trade on Thursday
input bool InpTradeOnFriday = true; // Trade on Friday
input bool InpFridayCloseTrades  = true;  // Close Friday Trades Before Weekend
input string  InpFridayCloseTime  = "20:45"; // Friday Trade Close Time (GMT)
input int InpTradeHistoryDays = 3; // Trade History In Days

input group "  Trade Hours Settings  "
input bool InpUseDailyTradingHours = false; // Use Daily Trading Times
input string InpDailyTradeStartTime = "01:30"; // Daily Trading Open Time (GMT)
input string InpDailyTradeEndTime = "21:00"; // Daily Trading Close Time (GMT)

//+------------------------------------------------------------------+
//| Account global variables
//+------------------------------------------------------------------+

long magicNumber;

//--- Account variables
double accountStartingBalance;
double dailyAccountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
double dailyEqtyLossPercent = InpDaily_EqtyLossAmount / 100;
double dailyEqtyProfitPercent = InpDaily_EqtyProfitAmount / 100;

//--- Violation variables
bool accountBalanceViolation = false;
bool accountExposureViolation = false;
bool accountProfitTargetHit = false;
bool dailyEquityViolation = false;
bool accountDailyProfitTargetHit = false;
bool fridayMarketClose = false;
bool tradeDayOfWeekViolation = false;
bool tradeHoursViolation = false;


//--- Account orders variables
int  globalOrders;            // number of active orders
int  globalSymbolOrderCount = 0; // number of active orders for this symbol
bool  globalSymbolOrdersMaxed = false;
int  globalDeals;             // number of deals in the trade history cache
int  globalHistoryOrders;    // number of orders in the trade history cache
//--- Account positions variables
int  globalPositions;         // number of open positions
bool  globalSymbolPositionsMaxed = false;
int  globalSymbolPositionCount = 0; // number of open positions for this symbol

//--- Account history variables
bool historyStarted = false;        // flag of initialization of history
datetime  startTradeHistory;        // start date of the trade history in cache
datetime  endTradeHistory;          // end date of the trade history in cache



//+------------------------------------------------------------------+
//| Load account trade history
//+------------------------------------------------------------------+
void loadTradeHistory()
  {
   endTradeHistory = TimeCurrent();
   startTradeHistory = endTradeHistory - InpTradeHistoryDays * PeriodSeconds(PERIOD_D1);
   InitHistory();
  }

//+------------------------------------------------------------------+
//| Load account trade history
//+------------------------------------------------------------------+
void InitHistory()
  {

   bool seletedHistory = HistorySelect(startTradeHistory, endTradeHistory);
   if(!seletedHistory)
      return;

   globalOrders = OrdersTotal();
   globalPositions = PositionsTotal();
   globalDeals = HistoryDealsTotal();
   globalHistoryOrders = HistoryOrdersTotal();
   historyStarted = true;
  }



//+------------------------------------------------------------------+
//| Set the starting balance of trading account
//+------------------------------------------------------------------+
double setAccountStartingBalance()
  {
   const double accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);

   if(InpAccount_StartingBalance == 0)
      return accountBalance;
   else
      return InpAccount_StartingBalance;
  }


//+------------------------------------------------------------------+
//| Check for any trading account violations that may have occured
//+------------------------------------------------------------------+
bool hasTradingViolations()
  {
   return (accountBalanceViolation || accountProfitTargetHit || accountExposureViolation
           || dailyEquityViolation || accountDailyProfitTargetHit || tradeDayOfWeekViolation
           || fridayMarketClose || tradeHoursViolation);
  }


//+------------------------------------------------------------------+
//| Calculate custom magic number based on account number, symbol name, and timeframe
//+------------------------------------------------------------------+
void calculateCustomMagicNumber()
  {

   const long accountNumber = AccountInfoInteger(ACCOUNT_LOGIN);
   const string symbolName = Symbol();
   const int timeframe = PeriodSeconds(InpHigher_Timeframe);

   const long currentChartId = ChartID();
   const string currentChartIdString =  IntegerToString(currentChartId);
   const string chartMagicString = StringSubstr(currentChartIdString, (StringLen(currentChartIdString) - 4), 4);
   const string customMagicString = IntegerToString(accountNumber) + eaName + symbolName + IntegerToString(timeframe);

   int i = 0, h = 0, j = 0;
   for(i = 0; i < StringLen(customMagicString); i++)
     {
      j = StringGetCharacter(customMagicString, i);
      h = (h << 5) + h + j;
     }

   magicNumber = MathAbs(h);
  }
//+------------------------------------------------------------------+



//+-----------------------------------------------------------------------------------+
// Check to see if the number of open positions and orders has exceeded the max account exposure
//+-----------------------------------------------------------------------------------+
void checkMaxAccountExposure()
  {
   if(!InpAccountBalanceProtection && InpMaxAccountExposurePercentage == 0)
      return;

   const uint totalNumberPostions = globalPositions;
   const uint totalNumberOfOrders = globalOrders;
   const double accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);

   double totalRiskAmount = 0;
   double positionRiskAmount = 0;
   double orderRiskAmount = 0;
   double currentAtRiskPercentage = 0;

// If there are no positions or orders, stop the process
   if(totalNumberPostions == 0 && totalNumberOfOrders == 0 && !accountExposureViolation)
      return;


// Only check the positions if there are more than 1
   if(totalNumberPostions != 0)
      positionRiskAmount = checkAllPositionRisk();

// Only check the orders if there are more than 1
   if(totalNumberOfOrders != 0)
      orderRiskAmount = checkAllOrderRisk();


   totalRiskAmount = positionRiskAmount + orderRiskAmount;

   currentAtRiskPercentage = ((totalRiskAmount / accountBalance) * 100);

   if(currentAtRiskPercentage >= InpMaxAccountExposurePercentage)
     {
      accountExposureViolation = true;
     }
   else
     {
      if(accountExposureViolation)
        {
         accountExposureViolation = false;
        }
     }

  }


//+------------------------------------------------------------------+
//|Check the current risk amount for all open positions
//+------------------------------------------------------------------+
double checkAllPositionRisk()
  {
   double totalPositionRiskAmount = 0.0;
   const int totalNumberPostions = globalPositions;

   for(int i = totalNumberPostions - 1; i >= 0; i--)
     {
      const double positionOpenPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      const double positionVolume = PositionGetDouble(POSITION_VOLUME);
      const double positionStopLoss = PositionGetDouble(POSITION_SL);
      const string positionSymbol = PositionGetSymbol(i);

      // Calculate the risk of each position
      const double riskAmount = getRiskAmount(positionSymbol, positionOpenPrice, positionStopLoss, positionVolume);
      totalPositionRiskAmount += riskAmount;
     }

   return totalPositionRiskAmount;
  }


//+------------------------------------------------------------------+
//|Check the current risk amount for all open orders
//+------------------------------------------------------------------+
double checkAllOrderRisk()
  {
   double totalOrderRiskAmount = 0.0;
   const int totalNumberOfOrders = globalOrders;

   for(int i = totalNumberOfOrders - 1; i >= 0; i--)
     {
      const string orderSymbol = OrderGetString(ORDER_SYMBOL);
      const double orderEntry = OrderGetDouble(ORDER_PRICE_OPEN);
      const double orderStopLoss = OrderGetDouble(ORDER_SL);
      const double orderVolume = OrderGetDouble(ORDER_VOLUME_CURRENT);

      // Calculate the risk of each order
      const double riskAmount = getRiskAmount(orderSymbol, orderEntry, orderStopLoss, orderVolume);
      totalOrderRiskAmount += riskAmount;
     }

   return totalOrderRiskAmount;
  }

//+------------------------------------------------------------------+
//| Calculate the dollar risk size of a position or order
//+------------------------------------------------------------------+
double getRiskAmount(string symbol, double entry, double stop, double volume)
  {

   double dollarRiskAmount;
   const double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
   const double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
   const double maxLossInPoints = MathAbs(entry - stop);
   double calculateValuePerUnitLot;

   if(tickSize == 0 || tickValue == 0)
      return 0.0;

   calculateValuePerUnitLot = tickValue / tickSize;

   dollarRiskAmount = NormalizeDouble(volume * calculateValuePerUnitLot * maxLossInPoints, 2);

   return dollarRiskAmount;

  }



//+------------------------------------------------------------------+
//| Check for daily account balance violations
//+------------------------------------------------------------------+
void monitorDailyBalance()
  {
   const double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   const double currentProfit = AccountInfoDouble(ACCOUNT_PROFIT);
   const double dailyEquityLimit = dailyAccountBalance - (dailyAccountBalance * dailyEqtyLossPercent);
   const double dailyEquityProfit = dailyAccountBalance + (dailyAccountBalance * dailyEqtyProfitPercent);

   if(InpDaily_EquityProtection)
     {

      if(currentEquity <= dailyEquityLimit)
        {
         closePositions(true, true);
         closePendingOrders(true, true);
         dailyEquityViolation = true;
        }
      else
         if(currentEquity >= dailyEquityProfit && dailyEqtyProfitPercent != 0.0)
           {
            closePositions(true, true);
            closePendingOrders(true, true);
            accountDailyProfitTargetHit = true;
           }
         else
           {
            dailyEquityViolation = false;
           }

     }
   else
     {
      dailyEquityViolation = false;
     }

  }

//+------------------------------------------------------------------+
//| Monitor account profit and lost level
//+------------------------------------------------------------------+
void monitorAccountPL()
  {
   const double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   const double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);

   if(InpAccountBalanceProtection)
     {

      if(((InpAccount_BalanceLossAmount > 0)
          && (currentBalance <= InpAccount_BalanceLossAmount))
         || (currentEquity < InpAccount_BalanceLossAmount))
        {
         closePositions(true, true);
         closePendingOrders(true, true);
         accountBalanceViolation = true;
        }
     }


   if((InpAccount_ProfitTarget > 0 && InpAccount_ProfitTarget > dailyAccountBalance)
      && (currentEquity >= InpAccount_ProfitTarget))
     {
      closePositions(true, true);
      closePendingOrders(true, true);
      accountProfitTargetHit = true;
     }

  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Check for the close of the market on Friday's
//+------------------------------------------------------------------+
void checkFridayClose()
  {
   MqlDateTime dt;
   datetime gmtTime = TimeGMT(dt);

// If it's not Friday then skip all of this
   if(dt.day_of_week != (ENUM_DAY_OF_WEEK)FRIDAY)
     {
      fridayMarketClose = false;
     }
   else
     {
      if(InpFridayCloseTrades && FridayTimeIsActive())
        {
         closePositions(true, true);
         closePendingOrders(true, true);
         fridayMarketClose = true;
        }
     }
  }

//+------------------------------------------------------------------+
//|Check if it's Friday and the market is about to close.
//+------------------------------------------------------------------+
bool FridayTimeIsActive()
  {
   MqlDateTime dt;
   datetime gmt_time = TimeGMT(dt);

   datetime endTime = StringToTime(TimeToString(gmt_time, TIME_DATE) + " " + InpFridayCloseTime);

   if(dt.day_of_week == (ENUM_DAY_OF_WEEK)FRIDAY && gmt_time >= endTime)
      return(true);

   return(false);

  }


//+------------------------------------------------------------------+
//| Check non trading times during the day.
//+------------------------------------------------------------------+
void checkTradingDailyTimes()
  {
   const datetime gmt_time = TimeGMT();

   const datetime eaDailyTradingStartTime = StringToTime(TimeToString(gmt_time, TIME_DATE) + " " + InpDailyTradeStartTime);
   const datetime eaDailyTradingStopTime = StringToTime(TimeToString(gmt_time, TIME_DATE) + " " + InpDailyTradeEndTime);

// Trigger trading hours violations if outside of set trading hours
   if((!tradeHoursViolation)
      && (gmt_time <= eaDailyTradingStartTime || gmt_time >= eaDailyTradingStopTime))
     {
      closePendingOrders(true, true);
      tradeHoursViolation = true;
     }

// Check when to lift the trading hours violation
   if((tradeHoursViolation)
      && (gmt_time >= eaDailyTradingStartTime && gmt_time <= eaDailyTradingStopTime))
     {
      tradeHoursViolation = false;
     }

  }

//+------------------------------------------------------------------+
//| Check which days to take trades
//+------------------------------------------------------------------+
void checkTradingDays()
  {
   MqlDateTime dt;
   datetime gmtTime = TimeGMT(dt);
   string dayOfWeekTxt = EnumToString((ENUM_DAY_OF_WEEK)dt.day_of_week);

   switch(dt.day_of_week)
     {
      case 1 :
         tradeDayOfWeekViolation = !InpTradeOnMonday;
         break;
      case 2 :
         tradeDayOfWeekViolation = !InpTradeOnTuesday;
         break;
      case 3 :
         tradeDayOfWeekViolation = !InpTradeOnWednesday;
         break;
      case 4 :
         tradeDayOfWeekViolation = !InpTradeOnThursday;
         break;
      case 5 :
         tradeDayOfWeekViolation = !InpTradeOnFriday;
         break;
      default:
         tradeDayOfWeekViolation = false;
         break;
     }

  }
//+------------------------------------------------------------------+
