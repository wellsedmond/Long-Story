#include "TicketTerminal.h"
#include "Brushes/SlateRoundedBoxBrush.h"
#include "Serialization/MemoryReader.h"
#include "Misc/FileHelper.h"
#include "EmberPawn.h"
#include "Blueprint/WidgetTree.h"
#include "Components/AudioComponent.h"
#include "Components/BoxComponent.h"
#include "Components/Button.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/Image.h"
#include "Components/PointLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/TextBlock.h"
#include "Components/WidgetComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/Texture2D.h"
#include "Engine/World.h"
#include "ImageUtils.h"
#include "Kismet/GameplayStatics.h"
#include "ProceduralMeshComponent.h"
#include "Sound/SoundWaveProcedural.h"
#include "TimerManager.h"
#include "UObject/ConstructorHelpers.h"
#include "Materials/MaterialInterface.h"
#if WITH_EDITOR
#include "Materials/Material.h"
#include "Materials/MaterialExpressionVertexColor.h"
#include "Materials/MaterialExpressionTextureSample.h"
#include "Materials/MaterialExpressionConstant.h"
#endif

namespace
{
#if WITH_EDITOR
// One shared material per surface, including all sixteen instances.
UMaterialInterface* Surface(bool bPrint)
{
 static TWeakObjectPtr<UMaterial> Cached[2];
 if(Cached[bPrint].IsValid())return Cached[bPrint].Get();
 UMaterial* Mat=NewObject<UMaterial>(GetTransientPackage(),NAME_None,RF_Transient);
 Mat->TwoSided=true;
 auto* Props=Mat->GetEditorOnlyData();
 if(bPrint){
  auto* Sample=NewObject<UMaterialExpressionTextureSample>(Mat);
  Sample->Texture=FImageUtils::ImportFileAsTexture2D(FPaths::ProjectContentDir()/TEXT("EmberData/TerminalStock.png"));
  if(!Sample->Texture)return nullptr;
  Mat->GetExpressionCollection().AddExpression(Sample);
  Props->BaseColor.Connect(0,Sample);
 }else{
  auto* Color=NewObject<UMaterialExpressionVertexColor>(Mat);
  Mat->GetExpressionCollection().AddExpression(Color);
  Props->BaseColor.Connect(0,Color);
  auto* Metal=NewObject<UMaterialExpressionConstant>(Mat);
  Metal->R=.53f;Mat->GetExpressionCollection().AddExpression(Metal);
  Props->Metallic.Connect(0,Metal);
  auto* Rough=NewObject<UMaterialExpressionConstant>(Mat);
  Rough->R=.39f;Mat->GetExpressionCollection().AddExpression(Rough);
  Props->Roughness.Connect(0,Rough);
 }
 Mat->PreEditChange(nullptr);Mat->PostEditChange();
 Cached[bPrint]=Mat;
 return Mat;
}
void Decal(UProceduralMeshComponent* Mesh,int32 Section,FVector Center,FVector Right,FVector Up,bool bTicket)
{
 const float Start=bTicket?0.f:.501f;
 const FVector Normal=FVector::CrossProduct(Right,Up).GetSafeNormal();
 const TArray<FVector> P={Center-Right+Up,Center+Right+Up,Center+Right-Up,Center-Right-Up};
 const TArray<FVector2D> UV={{0,Start},{1,Start},{1,Start+.498f},{0,Start+.498f}};
 Mesh->CreateMeshSection(Section,P,{0,1,2,0,2,3},{Normal,Normal,Normal,Normal},UV,TArray<FColor>(),TArray<FProcMeshTangent>(),false);
 Mesh->SetMaterial(Section,Surface(true));
}
#endif

void Tone(AActor* Source,float Hz,float Duration,bool Motor=false)
{
 constexpr int32 Rate=22050;
 TArray<int16> Samples;
 Samples.SetNum(FMath::RoundToInt(Duration*Rate));
 for(int32 I=0;I<Samples.Num();I++){
  const float T=float(I)/Rate;
  const float Envelope=Motor?.35f+.65f*FMath::Abs(FMath::Sin(T*47)):1-T/Duration;
  Samples[I]=int16(5000*Envelope*FMath::Sin(2*PI*Hz*T+(Motor?FMath::Sin(T*110):0)));
 }
 auto* Wave=NewObject<USoundWaveProcedural>();
 Wave->NumChannels=1;Wave->SetSampleRate(Rate);Wave->Duration=Duration;
 Wave->QueueAudio(reinterpret_cast<const uint8*>(Samples.GetData()),Samples.Num()*2);
 if(auto* Audio=UGameplayStatics::SpawnSoundAtLocation(Source,Wave,Source->GetActorLocation())){
  FTimerHandle Timer;
  Source->GetWorldTimerManager().SetTimer(Timer,FTimerDelegate::CreateWeakLambda(Audio,[Audio](){Audio->Stop();}),Duration+.05f,false);
 }
}
UStaticMesh* Cube()
{
 static ConstructorHelpers::FObjectFinder<UStaticMesh> Asset(TEXT("/Engine/BasicShapes/Cube.Cube"));
 return Asset.Object;
}
void Place(UCanvasPanel* Panel,UWidget* Widget,float X,float Y,float W,float H)
{
 auto* Slot=Panel->AddChildToCanvas(Widget);
 Slot->SetPosition(FVector2D(X,Y)); Slot->SetSize(FVector2D(W,H));
}
}

TSharedRef<SWidget> UArenaTerminalWidget::RebuildWidget()
{
 if(WidgetTree&&!Arena){
  auto* Root=WidgetTree->ConstructWidget<UCanvasPanel>();
  WidgetTree->RootWidget=Root;
  auto* Art=WidgetTree->ConstructWidget<UImage>();
  const bool bShop=IsA<UMerchTerminalWidget>();
  static TWeakObjectPtr<UTexture2D> TicketArt,ShopArt;
  auto& Plate=bShop?ShopArt:TicketArt;
  if(!Plate.IsValid())Plate=FImageUtils::ImportFileAsTexture2D(FPaths::ProjectContentDir()/(bShop?TEXT("EmberData/Shop.jpg"):TEXT("EmberData/Terminal.png")));
  Art->SetBrushFromTexture(Plate.Get());
  const float Density=bShop?1.f:2.f;
  auto Layout=[&](UWidget* Widget,float X,float Y,float W,float H){
   Place(Root,Widget,X*Density,Y*Density,W*Density,H*Density);
  };
  Layout(Art,0,0,540,960);
  auto Label=[&](float X,float Y,float W,float H,int32 Size){
   auto* Text=WidgetTree->ConstructWidget<UTextBlock>();
   Layout(Text,X,Y,W,H);
   FSlateFontInfo Font=Text->GetFont();Font.Size=FMath::RoundToInt(Size*Density);Text->SetFont(Font);
   Text->SetJustification(ETextJustify::Center);
   Text->SetVisibility(ESlateVisibility::HitTestInvisible);
   return Text;
  };
  TimeLabel=bShop?Label(245,31,54,30,12):Label(309,44,190,53,28);
  DateLabel=bShop?Label(299,31,143,30,12):Label(309,96,190,36,14);
  TimeLabel->SetJustification(ETextJustify::Right);
  DateLabel->SetJustification(ETextJustify::Right);
  auto Button=[&](float Y,float H){
   auto* B=WidgetTree->ConstructWidget<UButton>();
   Layout(B,24,Y,492,H);
   FButtonStyle Style;
   FSlateBrush Clear;Clear.DrawAs=ESlateBrushDrawType::NoDrawType;
   Style.SetNormal(Clear);
   Style.SetHovered(FSlateRoundedBoxBrush(FLinearColor(1,.8,0,.10),30.f,FLinearColor::Yellow,5.f));
   Style.SetPressed(FSlateRoundedBoxBrush(FLinearColor(1,.76,0,.32),30.f,FLinearColor::Yellow,6.f));
   B->SetStyle(Style);
   return B;
  };
  if(bShop){
   Arena=Button(836,84);
   Arena->OnClicked.AddDynamic(this,&UArenaTerminalWidget::BuyMatch);
   Refresh();
   return Super::RebuildWidget();
  }
  Arena=Button(276,139); Match=Button(449,129);
  Arena->OnClicked.AddDynamic(this,&UArenaTerminalWidget::BuyArena);
  Match->OnClicked.AddDynamic(this,&UArenaTerminalWidget::BuyMatch);
  auto* Cover=WidgetTree->ConstructWidget<UImage>(UImage::StaticClass(),TEXT("StatusCover"));
  Cover->SetColorAndOpacity(FLinearColor(.002,.009,.027,1));
  Layout(Cover,0,158,540,448);
  Status=Label(0,320,540,210,21);
  Price=Label(0,611,540,45,16);
  Refresh();
 }
 return Super::RebuildWidget();
}
void UArenaTerminalWidget::Refresh()
{
 if(!Arena)return;
 const auto Now=FDateTime::Now();
 static const TCHAR* Days[]={TEXT("Пн"),TEXT("Вт"),TEXT("Ср"),TEXT("Чт"),TEXT("Пт"),TEXT("Сб"),TEXT("Вс")};
 static const TCHAR* Months[]={TEXT("янв"),TEXT("фев"),TEXT("мар"),TEXT("апр"),TEXT("май"),TEXT("июн"),TEXT("июл"),TEXT("авг"),TEXT("сен"),TEXT("окт"),TEXT("ноя"),TEXT("дек")};
 TimeLabel->SetText(FText::FromString(Now.ToString(TEXT("%H:%M"))));
 DateLabel->SetText(FText::FromString(FString::Printf(TEXT("%s, %d %s %d"),Days[int32(Now.GetDayOfWeek())],Now.GetDay(),Months[Now.GetMonth()-1],Now.GetYear())));
 if(IsA<UMerchTerminalWidget>())return;
 const FString Msg=Terminal.IsValid()?Terminal->Message:FString();
 const bool Busy=!Msg.IsEmpty();
 if(auto* Cover=WidgetTree->FindWidget(TEXT("StatusCover")))Cover->SetVisibility(Busy?ESlateVisibility::Visible:ESlateVisibility::Collapsed);
 Status->SetText(FText::FromString(Msg));
 Status->SetColorAndOpacity(Msg.StartsWith(TEXT("✓"))?FSlateColor(FLinearColor::Green):FSlateColor(FLinearColor::White));
 Price->SetText(FText::FromString(TEXT("Проход 500 ₽     •     Esc / E   Выйти")));
 Arena->SetVisibility(Busy?ESlateVisibility::Collapsed:ESlateVisibility::Visible);
 Match->SetVisibility(Arena->GetVisibility());
}
void UArenaTerminalWidget::BuyArena(){if(Terminal.IsValid())Terminal->Tap(false);}
void UArenaTerminalWidget::BuyMatch(){if(Terminal.IsValid())Terminal->Tap(true);}

AArenaTicket::AArenaTicket()
{
 auto* Card=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PrintedTicket"));
 SetRootComponent(Card);Card->SetStaticMesh(Cube());
 Card->SetCollisionEnabled(ECollisionEnabled::NoCollision);
 Card->SetRelativeScale3D(FVector(.144,.135,.002));
}

ATicketTerminal::ATicketTerminal()
{
 PrimaryActorTick.bCanEverTick=true;
 auto* Box=CreateDefaultSubobject<UBoxComponent>(TEXT("CabinetCollision"));
 SetRootComponent(Box);Box->InitBoxExtent(FVector(21,34,87.5));Box->SetCollisionProfileName(TEXT("BlockAll"));
 Cabinet=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Cabinet"));
 Cabinet->SetupAttachment(Box);Cabinet->SetCollisionEnabled(ECollisionEnabled::NoCollision);
 Display=CreateDefaultSubobject<UWidgetComponent>(TEXT("TouchDisplay"));
 Display->SetupAttachment(Box);Display->SetRelativeLocationAndRotation(FVector(17.9,5.8,39.43),FRotator(5.93,0,0));
 Display->SetDrawSize(FVector2D(1080,1920));Display->SetRelativeScale3D(FVector(1.,41.4/1080.,70.4/1920.));
 Display->SetWidgetSpace(EWidgetSpace::World);Display->SetWidgetClass(UArenaTerminalWidget::StaticClass());
 Display->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
 Display->SetCollisionResponseToAllChannels(ECR_Ignore);Display->SetCollisionResponseToChannel(ECC_Visibility,ECR_Block);
 Box->SetCollisionResponseToChannel(ECC_Visibility,ECR_Ignore);
 Display->SetRedrawTime(.5f);
 CameraInteractionPoint=CreateDefaultSubobject<USceneComponent>(TEXT("CameraInteractionPoint"));
 CameraInteractionPoint->SetupAttachment(Box);CameraInteractionPoint->SetRelativeLocationAndRotation(FVector(90.65,5.8,46.96),FRotator(-5.93,180,0));
 LED=CreateDefaultSubobject<UPointLightComponent>(TEXT("BlueLED"));
 LED->SetupAttachment(Box);LED->SetRelativeLocation(FVector(23,0,-12.7));
 LED->SetLightColor(FLinearColor(.03,1,.21));LED->SetAttenuationRadius(21);LED->SetCastShadows(false);
}
void ATicketTerminal::BeginPlay()
{
 Super::BeginPlay();
 if(bShop){
  // The actual cabinet is part of Merch.mesh. Align UMG with the tilted GLB screen.
  Display->SetDrawSize(FVector2D(540,960));
  Display->SetWidgetClass(UMerchTerminalWidget::StaticClass());
  Display->SetRelativeScale3D(FVector(1.,41.4/540.,70.4/960.));
  Display->SetRelativeLocationAndRotation(FVector(18.05,5.8,39.42),FRotator(5.93,0,0));
  CameraInteractionPoint->SetRelativeLocationAndRotation(FVector(90.65,5.8,46.96),FRotator(-5.93,180,0));
  LED->SetVisibility(false);
  Display->InitWidget();Refresh();
  return;
 }
 Display->SetWidgetClass(ArenaClass<UArenaTerminalWidget>(TEXT("WBP_TicketTerminal")));
 Display->InitWidget();Refresh();
 TArray<uint8> Data;
 if(!FFileHelper::LoadFileToArray(Data,*(FPaths::ProjectContentDir()/TEXT("EmberData/Terminal.bin"))))return;
 FMemoryReader R(Data);
 int32 Count,Num;R<<Count<<Num;
 if(Count<1||Count>30000||Num<3||Num>120000||Data.Num()!=8+Count*36+Num*4)return;
 TArray<FVector> P,N;TArray<FColor> Colors;TArray<int32> I;
 for(int32 J=0;J<Count;J++){
  float X,Y,Z,A,B,C,U,V,W;R<<X<<Y<<Z<<A<<B<<C<<U<<V<<W;
  P.Emplace(X,Y,Z);N.Emplace(A,B,C);Colors.Add(FLinearColor(U,V,W).ToFColor(false));
 }
 I.SetNum(Num);R.Serialize(I.GetData(),Num*4);
 Cabinet->CreateMeshSection(0,P,I,N,TArray<FVector2D>(),Colors,TArray<FProcMeshTangent>(),false);
#if WITH_EDITOR
 Cabinet->SetMaterial(0,Surface(false));
#else
 Cabinet->SetMaterial(0,LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/EngineDebugMaterials/VertexColor.VertexColor")));
#endif
}
void ATicketTerminal::ActivateScreen()
{
 Tone(this,680,.15);
 Display->SetRedrawTime(0);
 Refresh();
}
void ATicketTerminal::Refresh()
{
 if(auto* UI=Cast<UArenaTerminalWidget>(Display->GetUserWidgetObject())){
  UI->Terminal=this;UI->Refresh();Display->RequestRenderUpdate();
 }
}
bool ATicketTerminal::IsNear(const FVector& Where) const
{
 const FVector P=GetActorTransform().InverseTransformPosition(Where);
 return P.X>21&&FMath::Abs(P.Y)<57&&FMath::Abs(P.Z)<24&&FVector2D(P.X-18.7,P.Y).Size()<150;
}
void ATicketTerminal::Tap(bool bMatch)
{
 auto* Hero=User.Get();
 if(!Hero||Hero->ActiveTerminal!=this||Hero->TerminalBlend<1||Hero->LeavingTerminal||GetWorld()->GetTimeSeconds()<NextTap||Paper)return;
 NextTap=GetWorld()->GetTimeSeconds()+.16;
 Tone(this,810,.09);
 if(bShop){FPlatformProcess::LaunchURL(TEXT("https://shop.hc-dragons.com/"),nullptr,nullptr);return;}
 if(bMatch){FPlatformProcess::LaunchURL(TEXT("https://tickets.hc-dragons.com/"),nullptr,nullptr);return;}
 if(Hero->TicketState||Hero->Credits<500||Hero->PendingTicket){
  Message=Hero->TicketState?TEXT("Билет уже выдан"):Hero->PendingTicket?TEXT("Билет уже печатается"):TEXT("Недостаточно средств");
  Tone(this,160,.28);Refresh();return;
 }
 Paper=GetWorld()->SpawnActor<AArenaTicket>(ArenaClass<AArenaTicket>(TEXT("BP_ArenaTicket")),GetActorLocation(),GetActorRotation());
 if(!Paper)return;
 Paper->SetActorScale3D(FVector(.144,.135,.002));
#if WITH_EDITOR
 auto* Print=NewObject<UProceduralMeshComponent>(Paper);
 Print->SetupAttachment(Paper->GetRootComponent());
 Print->SetCollisionEnabled(ECollisionEnabled::NoCollision);
 Print->RegisterComponent();
 Decal(Print,0,FVector(0,0,52),FVector(0,-50,0),FVector(-50,0,0),true);
#endif
 Hero->PendingTicket=this;PrintTime=0;
 Message=TEXT("Подготовка билета…");Refresh();Tone(this,1080,.16);Tone(this,118,1.35,true);
}
void ATicketTerminal::Tick(float Dt)
{
 Super::Tick(Dt);
 const int64 NewMinute=FDateTime::Now().ToUnixTimestamp()/60;
 if(Minute!=NewMinute){Minute=NewMinute;Refresh();}
 LED->SetIntensity((Paper?95:30)+12*FMath::Sin(GetWorld()->GetTimeSeconds()*5));
 if(!Paper)return;
 PrintTime+=Dt;
 const float T=FMath::SmoothStep(.42f,1.3f,PrintTime);
 Paper->SetActorLocation(GetActorTransform().TransformPosition(FVector(15.3+14.7*T,0,-14.3)));
 if(PrintTime-Dt<1.3f&&PrintTime>=1.3f)Tone(this,430,.18);
 if(PrintTime<1.8f)return;
 if(auto* Hero=User.Get()){
  Hero->Credits-=500;Hero->TicketState=1;Hero->PassItem=Paper;Hero->PendingTicket=nullptr;
  Paper->SetOwner(Hero);Paper->SetActorHiddenInGame(true);Hero->SaveTicket();
  Tone(this,1260,.28);
  Message=Hero->ActiveTerminal==this?TEXT("✓  Билет получен!\nПройдите через турникет."):TEXT("");
 }
 else Paper->Destroy();
 Paper=nullptr;Refresh();
}

AArenaTurnstile::AArenaTurnstile()
{
 PrimaryActorTick.bCanEverTick=true;
 SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Lane")));
 Barrier=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Barrier"));
 Barrier->SetupAttachment(GetRootComponent());Barrier->SetStaticMesh(Cube());
 Barrier->SetRelativeScale3D(FVector(.11,2.25,.73));Barrier->SetCollisionEnabled(ECollisionEnabled::NoCollision);
 LaneBlock=CreateDefaultSubobject<UBoxComponent>(TEXT("PassRequired"));
 LaneBlock->SetupAttachment(GetRootComponent());
 LaneBlock->InitBoxExtent(FVector(6,113,150));LaneBlock->SetRelativeLocation(FVector(0,0,150));
 LaneBlock->SetCollisionProfileName(TEXT("BlockAll"));
 Indicator=CreateDefaultSubobject<UPointLightComponent>(TEXT("Indicator"));
 Indicator->SetupAttachment(GetRootComponent());Indicator->SetRelativeLocation(FVector(62,-133,79));
 Indicator->SetLightColor(FLinearColor::Blue);Indicator->SetAttenuationRadius(60);Indicator->SetIntensity(260);Indicator->SetCastShadows(false);
}
bool AArenaTurnstile::IsNear(const FVector& Where) const
{
 const FVector P=GetActorTransform().InverseTransformPosition(Where);
 return !bUnlocked&&P.X>0&&P.X<155&&FMath::Abs(P.Y)<130&&FMath::Abs(P.Z-83)<34;
}
void AArenaTurnstile::Scan(AEmberPawn* Hero)
{
 if(!IsNear(Hero->GetActorLocation()))return;
 if(Hero->TicketState==1&&Hero->PassItem&&!Hero->PassItem->bUsed){
  Hero->PassItem->bUsed=true;Hero->TicketState=2;Hero->UsedSector=Sector;
  bUnlocked=true;Hero->Feedback=TEXT("Билет принят • Проход открыт");
  Tone(this,1240,.22);Hero->SaveTicket();
 }else{
  Indicator->SetLightColor(FLinearColor::Red);Tone(this,147,.33);
  Hero->Feedback=TEXT("Необходим билет для прохода");
 }
 Hero->MessageT=2.2f;
}
void AArenaTurnstile::Tick(float Dt)
{
 Super::Tick(Dt);
 if(bUnlocked)Indicator->SetLightColor(FLinearColor::Green);
 Open=FMath::FInterpConstantTo(Open,bUnlocked?1.f:0.f,Dt,2.7f);
 Barrier->SetRelativeLocation(FVector(0,0,52.5-134*Open));
 Barrier->SetVisibility(Open<.92f);
 LaneBlock->SetCollisionEnabled(Open<.92f?ECollisionEnabled::QueryAndPhysics:ECollisionEnabled::NoCollision);
}
