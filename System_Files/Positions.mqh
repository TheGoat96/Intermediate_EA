//+------------------------------------------------------------------+
//|                                                    Positions.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+



enum BreakEvenLevel
  {
   beLevel0 = 0, // No B.E.
   beLevel1 = 1, // 25% in Profit
   beLevel2 = 2, // 55% In Profit
   beLevel3 = 3, // 75% In Profit
   beLevel4 = 4, // 95% In Profit
  };


//+------------------------------------------------------------------+
//| EaPositions Object Class
//+------------------------------------------------------------------+
class EaPosition : public CObject
  {

public:
   double            entryPrice;
   double            initialStopLossPrice;
   double            initialTakeProfitPrice;
   double            initialVolume;
   double            initialRiskAmount;
   long              initialPositionTime;
   long              positionType;
   bool              isActivePosition;
   ulong             positionTicketId;
   long              positionMagicNumber;
   string            positionComment;
   string            positionSymbol;
   double            currentStopLossPrice;
   double            currentTakeProfitPrice;
   double            currentVolume;
   long              closePositionTime;
   bool              isProfitableTrade;
   double            currentPositionProfit;
   bool              partialTaken;

  };



//+------------------------------------------------------------------+
//| Positions Inputs
//+------------------------------------------------------------------+
input group "  Trade Rules  "
input int InpPositionsAllowedPerSymbol = 1; // Number Open Positions Per Symbol
input BreakEvenLevel InpBELevel = 3; // Set B.E. When Price In Range of TP
input bool InpTakePartialProfit = false; // Take Profit At B.E.
input double InpPartialBE_TradePercentage = 0.0; // Set B.E. Take Profit %


//+------------------------------------------------------------------+
//| Positions global variables
//+------------------------------------------------------------------+
CArrayObj eaPositions;

//--- Positions variables
double partialProfitPercentage = InpPartialBE_TradePercentage / 100;



//+------------------------------------------------------------------+
//| Monitor all open positions
//+------------------------------------------------------------------+
void monitorOpenPositions()
  {

   const double currentPrice = getCurrentPrice();

   for(int i = globalPositions - 1; i >= 0; i--)
     {

      const ulong positionTicket = PositionGetInteger(POSITION_TICKET);

      if(positionTicket > 0)
        {

         const long positionMagicNumber = PositionGetInteger(POSITION_MAGIC);
         const double positionOpenPrice = PositionGetDouble(POSITION_PRICE_OPEN);
         const double positionVolume = PositionGetDouble(POSITION_VOLUME);
         const double positionStopLoss = PositionGetDouble(POSITION_SL);
         const double positionTakeProfit = PositionGetDouble(POSITION_TP);
         const long positionType = PositionGetInteger(POSITION_TYPE);
         const string positionSymbol = PositionGetSymbol(i);
         const string positionComment = PositionGetString(POSITION_COMMENT);
         const long positionTime = PositionGetInteger(POSITION_TIME);
         const double positionCurrentProfit = PositionGetDouble(POSITION_PROFIT);

         // Check posistion is buy or sell
         const bool isBuy = positionType == 1 ? false : true;

         if(eaSymbol == positionSymbol && positionMagicNumber == magicNumber)
           {

            EaPosition* currentEaPosition = eaPositions.At(0);

            // Check for break evens, take profits etc
            checkBreakEvensTakeProfits(positionSymbol, positionMagicNumber, positionTicket, positionType,
                                       positionOpenPrice, positionStopLoss,positionTakeProfit,
                                       positionVolume, positionComment, positionCurrentProfit);

            // Monitor the profit and loss of the account
            monitorDailyBalance();
            monitorAccountPL();

           } // if symbol

        } // If ticket

     } // end for loop

  }




//+-----------------------------------------------------------------------------+
//| Check price action to see when to move stops according to price structure and position type
//+-----------------------------------------------------------------------------+
void checkBreakEvensTakeProfits(string positionSymbol, ulong positionMagicNumber, ulong positionTicket, long positionType,
                                double positionOpenPrice, double positionStopLoss,double positionTakeProfit,
                                double positionVolume, string positionComment = "", double positionCurrentProfit = 0.0)
  {

   EaPosition* currentEaPosition = eaPositions.At(0);
   const double currentSpreadDistance = getSpreadDistance();
   const double beEaInitTP = currentEaPosition.initialTakeProfitPrice;
   const double beEaInitSL = currentEaPosition.initialStopLossPrice;
   const double beEaCurrentTP = currentEaPosition.currentTakeProfitPrice;
   const double beEaCurrentSL = currentEaPosition.currentStopLossPrice;
   const string beEaComment = currentEaPosition.positionComment;
   const ulong beEaTicketNumber = currentEaPosition.positionTicketId;
   const double currentPrice = getCurrentPrice();
   const double beEAPrice = positionType == 1 ? positionOpenPrice - currentSpreadDistance
                            : positionOpenPrice + currentSpreadDistance;


// Set the current profit amount of position
   currentEaPosition.currentPositionProfit = positionCurrentProfit;

// Move stop loss to B.E. point and take partial profit if allowed
   if(InpBELevel != 0)
      if((positionType == 1 && currentPrice < setBeLevel(positionType, positionOpenPrice, beEaInitTP))
         || (positionType == 0 && currentPrice > setBeLevel(positionType, positionOpenPrice, beEaInitTP)))
         if(positionStopLoss == beEaInitSL)
           {
            if(trade.PositionModify(positionTicket, beEAPrice, positionTakeProfit))
              {
               if(InpTakePartialProfit)
                 {
                  partialCloseTrade(positionTicket, positionVolume,
                                    positionStopLoss, positionTakeProfit, positionCurrentProfit);
                 }

               currentEaPosition.currentStopLossPrice = beEAPrice;
               currentEaPosition.currentTakeProfitPrice = positionTakeProfit;
               return;
              }

           }



  }



//+------------------------------------------------------------------+
//| Close part of a given open position
//+------------------------------------------------------------------+
void partialCloseTrade(ulong positionTicket, double positionVolume, double positionStopLoss,
                       double positionTakeProfit, double positionCurrentProfit)
  {
   EaPosition* currentEaPosition = eaPositions.At(0);
   const double minVolume = SymbolInfoDouble(eaSymbol, SYMBOL_VOLUME_MIN);

// Can't do partial on min volume
   if(positionVolume == minVolume)
      return;

   const double modifiedVolume = NormalizeDouble((positionVolume * partialProfitPercentage), lotNormalizationSize);
   const double positionInitVolume = currentEaPosition.initialVolume;
   const double positionCurrentVolume = currentEaPosition.currentVolume;
   const bool positionPartialTaken = currentEaPosition.partialTaken;

   if(modifiedVolume > positionCurrentVolume)
      if(!positionPartialTaken)
         if(trade.PositionClosePartial(positionTicket, modifiedVolume, 10))
           {
            currentEaPosition.currentVolume = modifiedVolume;
            currentEaPosition.partialTaken = true;
           }
  }

//+------------------------------------------------------------------+
//| Set the Break Even price for a trade that is in profit
//+------------------------------------------------------------------+
double setBeLevel(long positionType, double entry, double takeProfit, int overRideLevel = -1)
  {

   double breakEvenLevel;
   int beInputLevel;
   const double level1Factor = MathAbs(entry - takeProfit) * .25;
   const double level2Factor = MathAbs(entry - takeProfit) * .55;
   const double level3Factor = MathAbs(entry - takeProfit) * .75;
   const double level4Factor = MathAbs(entry - takeProfit) * .95;

   const double bE_Level1Price = positionType == 0 ?  entry + level1Factor : entry - level1Factor;
   const double bE_Level2Price = positionType == 0 ?  entry + level2Factor : entry - level2Factor;
   const double bE_Level3Price = positionType == 0 ?  entry + level3Factor : entry - level3Factor;
   const double bE_Level4Price = positionType == 0 ?  entry + level4Factor : entry - level4Factor;

   if(overRideLevel == -1)
      beInputLevel = InpBELevel;
   else
      beInputLevel = overRideLevel;

   switch(beInputLevel)
     {
      case  1:
         breakEvenLevel = bE_Level1Price;
         break;
      case  2:
         breakEvenLevel = bE_Level2Price;
         break;
      case  3:
         breakEvenLevel = bE_Level3Price;
         break;
      case  4:
         breakEvenLevel = bE_Level4Price;
         break;
      default:
         breakEvenLevel = bE_Level1Price;
         break;
     }

   return breakEvenLevel;
  }









//+------------------------------------------------------------------+
//| Check limit for open positions per symbol
//+------------------------------------------------------------------+
void checkSymbolPositionsMaxed()
  {

   const int openPositionsAllowedPerSymbol = InpPositionsAllowedPerSymbol == 0 ? 1 : InpPositionsAllowedPerSymbol;
   const int numOpenPositionsThisSymbol = checkNumberPositionsBySymbol();

   if(numOpenPositionsThisSymbol == openPositionsAllowedPerSymbol)
     {
      globalSymbolPositionsMaxed = true;
      return;
     }

   globalSymbolPositionsMaxed = false;

  }


//+------------------------------------------------------------------+
//| Check the number of open positions by symbol
//+------------------------------------------------------------------+
int checkNumberPositionsBySymbol()
  {

   string positionSymbol = "";

   const int totalNumberPostions = globalPositions;
   int currentSymbolPositionCount = 0;

   if(totalNumberPostions == 0)
     {
      globalSymbolPositionCount = currentSymbolPositionCount;
      return 0;
     }

   for(int i = totalNumberPostions - 1; i >= 0; i--)
     {
      const ulong ticket = PositionGetTicket(i);

      if(ticket > 0)
        {
         const string currentSymbol = PositionGetString(POSITION_SYMBOL);
         const long positionMagicNumber = PositionGetInteger(POSITION_MAGIC);

         if(currentSymbol == eaSymbol && positionMagicNumber == magicNumber)
            currentSymbolPositionCount++;

        }
     }

   globalSymbolPositionCount = currentSymbolPositionCount;
   return currentSymbolPositionCount;

  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Initial set up for ea active position
//+------------------------------------------------------------------+
void setActivePositionData(string positionSymbol, ulong positionTicket, long positionType, double positionOpenPrice,
                           double positionStopLoss, double positionTakeProfit, double positionVolume, long positionMagicNumber,
                           long positionTime, string positionComment, double positionCurrentProfit)
  {

   EaPosition* currentPosition = new EaPosition();

   currentPosition.entryPrice = NormalizeDouble(positionOpenPrice, symbolDigits);
   currentPosition.initialStopLossPrice = NormalizeDouble(positionStopLoss, symbolDigits);
   currentPosition.initialTakeProfitPrice = NormalizeDouble(positionTakeProfit, symbolDigits);
   currentPosition.currentStopLossPrice = NormalizeDouble(positionStopLoss, symbolDigits);
   currentPosition.currentTakeProfitPrice = NormalizeDouble(positionTakeProfit, symbolDigits);
   currentPosition.initialVolume = positionVolume;
   currentPosition.positionType = positionType;
   currentPosition.isActivePosition = true;
   currentPosition.positionTicketId = positionTicket;
   currentPosition.positionMagicNumber = positionMagicNumber;
   currentPosition.positionComment = positionComment;
   currentPosition.positionSymbol = positionSymbol;
   currentPosition.initialPositionTime = positionTime;
   currentPosition.currentPositionProfit = positionCurrentProfit;
   currentPosition.partialTaken = false;

   eaPositions.Insert(currentPosition, 0);

  }



//+------------------------------------------------------------------+
//| Set the pieces of data for active ea position before deactiving it
//+------------------------------------------------------------------+
void setPreviousPositionData(double positionStopLoss, double positionTakeProfit,
                             double positionVolume, double positionProfit, long positionTime)
  {

// Grab the current ea position in the array
   EaPosition* currentPosition = eaPositions.At(0);
   EaPosition* previousPosition = new EaPosition();

   if(positionProfit > 0)
      currentPosition.isProfitableTrade = true;
   else
      currentPosition.isProfitableTrade = false;


   currentPosition.currentStopLossPrice = NormalizeDouble(positionStopLoss, symbolDigits);
   currentPosition.currentTakeProfitPrice = NormalizeDouble(positionTakeProfit, symbolDigits);
   currentPosition.currentVolume = positionVolume;
   currentPosition.closePositionTime =positionTime;
   currentPosition.isActivePosition = false;
   currentPosition.currentPositionProfit = positionProfit;

// Set Previous Ea Position
   previousPosition = currentPosition;
   eaPositions.Insert(previousPosition, 1);

  }



//+------------------------------------------------------------------+
//| Close all open position
//+------------------------------------------------------------------+
void closePositions(bool closeAll, bool closeSellOnly)
  {

   for(int i = globalPositions - 1; i >= 0; i--)
     {

      const ulong ticket = PositionGetTicket(i);

      if(ticket > 0)
        {

         const string currentSymbol = PositionGetString(POSITION_SYMBOL);
         const long positionMagicNumber = PositionGetInteger(POSITION_MAGIC);

         if(currentSymbol == eaSymbol && positionMagicNumber == magicNumber)
           {
            const long positionDirection = PositionGetInteger(POSITION_TYPE);

            if(closeAll)
               trade.PositionClose(ticket);
            else
               if(closeSellOnly && positionDirection == POSITION_TYPE_SELL)
                  trade.PositionClose(ticket);
               else
                  if(!closeSellOnly && positionDirection == POSITION_TYPE_BUY)
                     trade.PositionClose(ticket);

           }

        }


     }

  }
//+------------------------------------------------------------------+
