//+------------------------------------------------------------------+
//|                                                   GridLayout.mq5 |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#define  Grid_Included true

//---- Enum for InpGridMultiplier
enum DecimalAccuracy
  {
   postDecimal10000 = 1, // .0001
   postDecimal1000 = 2, // .001
   postDecimal100 = 3, // .01
   postDecimal10 = 4, // .1
   preDecimal1 = 5, // 1
   preDecimal10 = 6, // 10
   preDecimal100 = 7, // 100
   preDecimal1000 = 8, // 1000
  };


enum GridSpacing
  {
   gridQuarter = 1, // Grid Quarter Spacing
   gridHalf = 2, // Grid Half Spacing
   gridWhole = 3, // Grid Whole Spacing
  };


//+------------------------------------------------------------------+
//| Grid Inputs
//+------------------------------------------------------------------+
input group "  Grid Settings  "
input GridSpacing InpGridSpacing = 1; // Set Grid Spacing
input DecimalAccuracy InpGridMultiplier = 3; // Set Decimal Accuracy

//+------------------------------------------------------------------+
//| Global Variables Grid Layout
//+------------------------------------------------------------------+
double eaPriceOpen;
double gridILReplicateFactor;
double gridInit00Line;
double gridInit10Line;
double gridInit20Line;
double gridInit25Line;
double gridInit40Line;
double gridInit50Line;
double gridInit80Line;
double grid20LineFactor;
double grid50LineFactor;
double grid10LineFactor;
double grid25LineFactor;
double currentGridCeilingPrice;
double currentGridFloorPrice;

double smallestLineFactor;
double largestLineFactor;
double singleZoneFactor;
double global1PctFactor;
double globalHalfPctFactor;
double globalQuaterPctFactor;
//+------------------------------------------------------------------+




//+------------------------------------------------------------------+
//| Set the grid multiplier factor
//+------------------------------------------------------------------+
double setGridMultiplier()
  {
   double multiplier;

   switch(InpGridMultiplier)
     {
      case  1:
         multiplier = .0001;
         break;
      case  2:
         multiplier = .001;
         break;
      case  3:
         multiplier = .01;
         break;
      case  4:
         multiplier = .1;
         break;
      case  5:
         multiplier = 1;
         break;
      case  6:
         multiplier = 10;
         break;
      case  7:
         multiplier = 100;
         break;
      case  8:
         multiplier = 1000;
         break;
      default:
         multiplier = .001;
         break;
     }

   return multiplier;

  }


//+------------------------------------------------------------------+
//| Initialize grid layout
//+------------------------------------------------------------------+
bool initGridLines(bool resetLinesOnly)
  {

   if(resetLinesOnly)
      ObjectsDeleteAll(0, 0, OBJ_HLINE);
   else
      ObjectsDeleteAll(0, 0);

   eaPriceOpen = getBidPrice();
   if(eaPriceOpen !=0)
     {
      setGridValues();
      if(InpGridSpacing == 1)
        {
         replicateILLevelsOnChart("major", 0, gridInit00Line);
         replicateILLevelsOnChart("minor", 10, gridInit10Line);
         replicateILLevelsOnChart("major", 25, gridInit25Line);
         replicateILLevelsOnChart("minor", 40, gridInit40Line);
         replicateILLevelsOnChart("major", 50, gridInit50Line);
        }

      if(InpGridSpacing == 2)
        {
         replicateILLevelsOnChart("major", 0, gridInit00Line);
         replicateILLevelsOnChart("minor", 20, gridInit20Line);
         replicateILLevelsOnChart("major", 50, gridInit50Line);
         replicateILLevelsOnChart("minor", 80, gridInit80Line);
        }

      if(InpGridSpacing == 3)
        {
         replicateILLevelsOnChart("major", 0, gridInit00Line);
         replicateILLevelsOnChart("minor", 50, gridInit50Line);
        }
      return(true);
     }

   return(false);
  }

//+------------------------------------------------------------------+
//| If price moves outside of the set IL lines, recreate them.
//+------------------------------------------------------------------+
void institutionalLinesRange(double currentPrice)
  {

   const double ilGridFactor = InpGridSpacing == 1 ? gridILReplicateFactor * 2 : gridILReplicateFactor * 3;
   const double ilGridCeiling = gridInit00Line + ilGridFactor;
   const double ilGridFloor = gridInit00Line - ilGridFactor;
   const double lineFactor = InpGridSpacing == 1 ? grid25LineFactor
                             : InpGridSpacing == 2 ? grid50LineFactor
                             : gridILReplicateFactor;

   if((priceDistanceInRange(currentGridCeilingPrice, currentPrice, lineFactor) || currentPrice > ilGridCeiling)
      || (priceDistanceInRange(currentGridFloorPrice, currentPrice, lineFactor) || currentPrice < ilGridFloor))
     {
      removeLines();
      initGridLines(true);
     }
  }


//+------------------------------------------------------------------+
//| Remove a IL lines from the current chart
//+------------------------------------------------------------------+
void removeLines()
  {
   int AllInstitutionalLines = ObjectsTotal(0, 0, OBJ_HLINE);

   for(int i = AllInstitutionalLines - 1; i >= 0; i--)
     {
      string ObjName = ObjectName(0, i, 0, OBJ_HLINE);
      bool  deletedLine = ObjectDelete(0, ObjName);
     }

  }

//+------------------------------------------------------------------+
//| Set the first set of Institutional Lines Values
//+------------------------------------------------------------------+
void setGridValues()
  {

   gridILReplicateFactor = setGridMultiplier();
   grid10LineFactor = gridILReplicateFactor * 0.1;
   grid20LineFactor = gridILReplicateFactor * 0.2;
   grid25LineFactor = gridILReplicateFactor * 0.25;
   grid50LineFactor = gridILReplicateFactor * 0.5;

   eaPriceOpen = NormalizeDouble(MathCeil(eaPriceOpen / gridILReplicateFactor) * gridILReplicateFactor, symbolDigits);
   gridInit10Line = eaPriceOpen + grid10LineFactor;
   gridInit20Line = eaPriceOpen + grid20LineFactor;
   gridInit25Line = eaPriceOpen + grid25LineFactor;
   gridInit50Line = eaPriceOpen + grid50LineFactor;
   gridInit40Line = gridInit50Line - grid10LineFactor;
   gridInit80Line = eaPriceOpen - grid20LineFactor;
   gridInit00Line = eaPriceOpen;

   if(InpGridSpacing == 1)
     {
      drawILOnchart("major", 0, eaPriceOpen);
      drawILOnchart("minor", 10, gridInit10Line);
      drawILOnchart("major", 25, gridInit25Line);
      drawILOnchart("minor", 40, gridInit40Line);
      drawILOnchart("major", 50, gridInit50Line);
     }

   if(InpGridSpacing == 2)
     {
      drawILOnchart("major", 0, eaPriceOpen);
      drawILOnchart("minor", 20, gridInit20Line);
      drawILOnchart("major", 50, gridInit50Line);
      drawILOnchart("minor", 80, gridInit80Line);
     }


   if(InpGridSpacing == 3)
     {
      drawILOnchart("major", 0, eaPriceOpen);
      drawILOnchart("major", 50, gridInit50Line);
     }

  }
//+------------------------------------------------------------------+



//+------------------------------------------------------------------+
//| Draw Institutional Line on the Chart
//+------------------------------------------------------------------+
bool drawILOnchart(string ilLevel, int ilLevelNum, double price)
  {

   const long      chart_ID = 0;
   const int       sub_window = 0;
   string          ilLineName;
   int             ilLineWidth;
   color           ilLineColor;
   ENUM_LINE_STYLE ilLineStyle = STYLE_SOLID;
   bool            isBackGrd = false;
   bool            isSelection = false;
   bool            isHidden = false;
   long            zOrder = 3;


   if(ilLevel == "major")
     {
      ilLineColor = clrWhiteSmoke;
      ilLineWidth = 4;
     }
   else
     {
      ilLineColor = clrSeaGreen;
      ilLineWidth = 3;
     }

   switch(ilLevelNum)
     {
      case 0 :
         ilLineName = "major00Line" + DoubleToString(price);
         break;
      case 10 :
         ilLineName = "minor10Line" + DoubleToString(price);
         break;
      case 20 :
         ilLineName = "minor20Line" + DoubleToString(price);
         break;
      case 25 :
         ilLineName = "major25Line" + DoubleToString(price);
         break;
      case 40 :
         ilLineName = "minor40Line" + DoubleToString(price);
         break;
      case 50 :
         ilLineName = "major50Line" + DoubleToString(price);
         break;
      case 80 :
         ilLineName = "minor80Line" + DoubleToString(price);
         break;
     }


   if(!ObjectCreate(chart_ID, ilLineName, OBJ_HLINE, 0, 0, price))
      return (false);

   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_COLOR, ilLineColor);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_STYLE, ilLineStyle);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_WIDTH, ilLineWidth);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_BACK, isBackGrd);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_SELECTABLE, isSelection);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_SELECTED, isSelection);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_HIDDEN, isHidden);
   ObjectSetInteger(chart_ID, ilLineName, OBJPROP_ZORDER, zOrder);

   return (true);

  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Update price in replicator according to grid spacing setting
//+------------------------------------------------------------------+
double setReplicationPrice(double price, bool replicateDown)
  {
   if(InpGridSpacing == 1)
      return replicateDown ? price + gridILReplicateFactor / 2 : price - gridILReplicateFactor / 2;
   else
      return replicateDown ? price + gridILReplicateFactor : price - gridILReplicateFactor;
  }

//+------------------------------------------------------------------+
//|  Replicate the Institutional Lines on the chart
//+------------------------------------------------------------------+
void replicateILLevelsOnChart(string ilLevel, int ilLevelNum, double price)
  {

   int replicateNum = 2;
   int totalReplicationCount = 0;
   int switchReplicationToDown = 0;
   double initialLinePrice = 0;


   switch(ilLevelNum)
     {
      case  0:
         initialLinePrice = eaPriceOpen;
         totalReplicationCount = 8;
         switchReplicationToDown = 5;
         break;
      case  10:
         initialLinePrice = eaPriceOpen + grid10LineFactor;
         totalReplicationCount = 8;
         switchReplicationToDown = 5;
         break;
      case  20:
         initialLinePrice = eaPriceOpen + grid20LineFactor;
         totalReplicationCount = 7;
         switchReplicationToDown = 4;
         break;
      case  25:
         initialLinePrice = eaPriceOpen + grid25LineFactor;
         totalReplicationCount = 7;
         switchReplicationToDown = 4;
         break;
      case  40:
         initialLinePrice = eaPriceOpen + grid50LineFactor - grid10LineFactor;
         totalReplicationCount = 7;
         switchReplicationToDown = 4;
         break;
      case  50:
         initialLinePrice = eaPriceOpen + grid50LineFactor;
         totalReplicationCount = 7;
         switchReplicationToDown = 4;
         break;
      case  80:
         initialLinePrice = eaPriceOpen - grid20LineFactor;
         totalReplicationCount = 7;
         switchReplicationToDown = 5;
         break;
     }

   while(replicateNum < switchReplicationToDown)
     {
      price = setReplicationPrice(price, true);
      drawILOnchart(ilLevel, ilLevelNum, price);
      replicateNum++;
     }

   if(replicateNum == switchReplicationToDown)
     {
      currentGridCeilingPrice = NormalizeDouble(price, symbolDigits);
      price = initialLinePrice;
     }

   while(replicateNum <= totalReplicationCount)
     {
      price = setReplicationPrice(price, false);
      drawILOnchart(ilLevel, ilLevelNum, price);
      if(replicateNum == totalReplicationCount && ilLevelNum == 0)
         currentGridFloorPrice = NormalizeDouble(price, symbolDigits);
      replicateNum++;
     }

  }
//+------------------------------------------------------------------+



//-------------------------------------------------------- Support functions for the Grid --------------------------------------------------------//

//+------------------------------------------------------------------+
//| Set Grid line factors
//+------------------------------------------------------------------+
void setLineFactors()
  {

   smallestLineFactor = InpGridSpacing == 1 ? grid10LineFactor
                        : InpGridSpacing == 2 ? grid20LineFactor
                        : grid50LineFactor;

   largestLineFactor = InpGridSpacing == 1 ? grid25LineFactor - grid10LineFactor
                       : InpGridSpacing == 2 ? grid50LineFactor - grid20LineFactor
                       : grid50LineFactor;

   singleZoneFactor = InpGridSpacing == 1 ? grid25LineFactor
                      : InpGridSpacing == 2 ? grid50LineFactor
                      : gridILReplicateFactor;

   global1PctFactor = gridILReplicateFactor * 0.01;
   globalHalfPctFactor = gridILReplicateFactor * 0.005;
   globalQuaterPctFactor = gridILReplicateFactor * 0.0025;

  }
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
//| Helper function to return ceiling or floor price on the grid, pending the spacing of grid
//+------------------------------------------------------------------+
double getCeilFloorGridPrice(bool ceiling, double pricePoint)
  {
   if(ceiling)
     {
      return InpGridSpacing == 1 ? NormalizeDouble(MathCeil(pricePoint / grid25LineFactor) * grid25LineFactor, symbolDigits)
             : InpGridSpacing == 2 ? NormalizeDouble(MathCeil(pricePoint / grid50LineFactor) * grid50LineFactor, symbolDigits)
             : NormalizeDouble(MathCeil(pricePoint / gridILReplicateFactor) * gridILReplicateFactor, symbolDigits);
     }
   else
     {
      return InpGridSpacing == 1 ? NormalizeDouble(MathFloor(pricePoint / grid25LineFactor) * grid25LineFactor, symbolDigits)
             : InpGridSpacing == 2 ? NormalizeDouble(MathFloor(pricePoint / grid50LineFactor) * grid50LineFactor, symbolDigits)
             : NormalizeDouble(MathFloor(pricePoint / gridILReplicateFactor) * gridILReplicateFactor, symbolDigits);
     }
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Find the closest major institutional line
//+------------------------------------------------------------------+
double findClosestMajorIl(double pricePoint)
  {
   double closestIlPrice;

   const double ceilingPrice = getCeilFloorGridPrice(true, pricePoint);

   const double floorPrice = getCeilFloorGridPrice(false, pricePoint);

   const double floorDistance = MathAbs(pricePoint - floorPrice);
   const double ceilDistance = MathAbs(ceilingPrice - pricePoint);

   return closestIlPrice = floorDistance < ceilDistance ? floorPrice : ceilingPrice;
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Check if a major institutional line is a 00 line
//+------------------------------------------------------------------+
bool isEvenMajorIl(double majorLinePrice)
  {
   const double closetMinorPrice = InpGridSpacing == 1 ? NormalizeDouble(majorLinePrice + grid10LineFactor, symbolDigits)
                                   : InpGridSpacing == 2 ? NormalizeDouble(majorLinePrice + grid20LineFactor, symbolDigits)
                                   : majorLinePrice;

   const string closetMinorPriceName = InpGridSpacing == 1 ? "minor10Line" + DoubleToString(closetMinorPrice)
                                       : InpGridSpacing == 2 ? "minor20Line" + DoubleToString(closetMinorPrice)
                                       : "minor50Line" + DoubleToString(closetMinorPrice);

   if(ObjectFind(0, closetMinorPriceName) == 0)
     {
      // Closest major line is a 00 line
      return true;
     }
   else
     {
      return false;
     }

  }
//+------------------------------------------------------------------+
