#include "EmberPawn.h"
#include "TicketTerminal.h"
#include "Camera/CameraTypes.h"
#include "Components/BoxComponent.h"
#include "Components/WidgetComponent.h"
#include "Components/WidgetInteractionComponent.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "ProceduralMeshComponent.h"

void AEmberPawn::SaveTicket()
{
 auto* Data=NewObject<UArenaPassSave>();
 Data->BalanceVersion=2;Data->State=TicketState;Data->Credits=Credits;Data->Sector=UsedSector;
 UGameplayStatics::SaveGameToSlot(Data,TEXT("LongArenaPass"),0);
}
void AEmberPawn::InstallTerminals()
{
 if(auto* Data=Cast<UArenaPassSave>(UGameplayStatics::LoadGameFromSlot(TEXT("LongArenaPass"),0))){
  TicketState=Data->State;UsedSector=Data->Sector;
  if(Data->BalanceVersion==2)Credits=Data->Credits;
  else SaveTicket();
  if(TicketState){
   PassItem=GetWorld()->SpawnActor<AArenaTicket>();
   if(PassItem){PassItem->SetActorHiddenInGame(true);PassItem->SetOwner(this);PassItem->bUsed=TicketState==2;}
  }
 }
 UClass* MachineClass=ArenaClass<ATicketTerminal>(TEXT("BP_TicketTerminal"));
 UClass* LaneClass=ArenaClass<AArenaTurnstile>(TEXT("BP_ArenaTurnstile"));
 for(int32 I=0;I<8;I++){
  const double A=PI*I/4.;
  const FRotator Facing(0,180.-45.*I,0);
  auto Point=[A](double U,double Radius,double H){
   return FVector(14400.-Radius*FMath::Cos(A)+U*FMath::Sin(A),1.22*Radius*FMath::Sin(A)+U*FMath::Cos(A),H);
  };
  // Same wall chord and 68 cm cabinets as ticketMount in geo.js.
  const double Step=2.*PI/256.,Mount=A+3.*Step;
  const double R=4950.*FMath::Cos(Step*.5);
  const FVector Wall(14400.-R*FMath::Cos(Mount),1.22*R*FMath::Sin(Mount),450.5);
  const FVector AlongWall=FVector(FMath::Sin(Mount),1.22*FMath::Cos(Mount),0).GetSafeNormal();
  const FVector Out(-AlongWall.Y,AlongWall.X,0);
  for(double U:{-34.,34.}){
   auto* Terminal=GetWorld()->SpawnActor<ATicketTerminal>(MachineClass,Wall+AlongWall*U+Out*20.5,Out.Rotation());
   if(Terminal)Terminals.Add(Terminal);
  }
  auto* Lane=GetWorld()->SpawnActor<AArenaTurnstile>(LaneClass,Point(0,4814,363),Facing);
  if(!Lane)continue;
  Turnstiles.Add(Lane);Lane->Sector=I;Lane->bUnlocked=TicketState==2&&I==UsedSector;
  const double Half=I==0?254.:175.;
  for(double Sign:{-1.,1.}){
   auto* Rail=NewObject<UBoxComponent>(Lane);
   Rail->SetupAttachment(Lane->GetRootComponent());
   Rail->InitBoxExtent(FVector(10,(Half-112.)*.5,150));
   Rail->SetRelativeLocation(FVector(0,Sign*(Half+112.)*.5,150));
   Rail->SetCollisionProfileName(TEXT("BlockAll"));Rail->RegisterComponent();
  }
  // Fill the gap between the annular foyer floor and the bowl at each gate.
  const double Mouth=(I%4==0)?2937.:(I%2==0?3718.85:3788.24);
  const FVector Start=Point(0,5005.,353),End=Point(0,Mouth,353);
  const FVector Mid=(Start+End)*.5;
  const FRotator Along=(Start-End).Rotation();
  for(int32 Side:{-1,0,1}){
   auto* Passage=NewObject<UBoxComponent>(Lane);
   Passage->SetupAttachment(Lane->GetRootComponent());
   Passage->InitBoxExtent(FVector(FVector::Dist(Start,End)*.5,Side?9.:Half,Side?150.:10.));
   const FVector Center=Mid+FVector(0,0,Side?160.:0.)+FVector(FMath::Sin(A),FMath::Cos(A),0)*Side*Half;
   Passage->SetRelativeLocationAndRotation(Lane->GetActorTransform().InverseTransformPosition(Center),Along-Facing);
   Passage->SetCollisionProfileName(TEXT("BlockAll"));Passage->RegisterComponent();
  }
 }
}
ATicketTerminal* AEmberPawn::NearbyMachine() const
{
 if(!GetCharacterMovement()->IsMovingOnGround()||OnWall||Vaulting||RollTime>0||KickTime>0)return nullptr;
 for(ATicketTerminal* M:Terminals)if(IsValid(M)&&M->IsNear(GetActorLocation()))return M;
 return nullptr;
}
AArenaTurnstile* AEmberPawn::NearbyLane() const
{
 for(AArenaTurnstile* M:Turnstiles)if(IsValid(M)&&M->IsNear(GetActorLocation()))return M;
 return nullptr;
}
void AEmberPawn::PressDisplay()
{
 if(ActiveTerminal&&TerminalBlend>=1&&!LeavingTerminal)Touch->PressPointerKey(EKeys::LeftMouseButton);
}
void AEmberPawn::ReleaseDisplay()
{
 if(ActiveTerminal)Touch->ReleasePointerKey(EKeys::LeftMouseButton);
}
void AEmberPawn::ExitTerminal()
{
 if(!ActiveTerminal||LeavingTerminal)return;
 LeavingTerminal=true;
 ReleaseDisplay();Touch->bEnableHitTesting=false;
 if(auto* PC=Cast<APlayerController>(Controller)){
  PC->bShowMouseCursor=false;PC->SetInputMode(FInputModeGameOnly());
 }
}
void AEmberPawn::UpdateTerminal(float Dt)
{
 if(!ActiveTerminal)return;
 auto& M=*ActiveTerminal;
 TerminalBlend=FMath::Clamp(TerminalBlend+(LeavingTerminal?-Dt:Dt),0.f,1.f);
 if(!LeavingTerminal){
  const float Alpha=FMath::SmoothStep(0.f,.72f,TerminalBlend);
  FVector Target=M.GetActorLocation()+M.GetActorForwardVector()*109;
  Target.Z=StartPosition.Z;
  FHitResult Hit;
  SetActorLocation(FMath::Lerp(StartPosition,Target,Alpha),true,&Hit);
  if(Hit.bBlockingHit){ExitTerminal();return;}
  SetActorRotation(FQuat::Slerp(StartFacing.Quaternion(),(-M.GetActorForwardVector()).Rotation().Quaternion(),Alpha));
  Touch->bEnableHitTesting=TerminalBlend>=1;
 }
 Body->SetVisibility(TerminalBlend<.44f);
 if(LeavingTerminal&&TerminalBlend<=0){
  if(auto* PC=Cast<APlayerController>(Controller)){
   PC->SetIgnoreLookInput(false);PC->SetIgnoreMoveInput(false);
  }
  M.Display->SetRedrawTime(.5f);
  if(!M.Paper){M.Message.Empty();M.User.Reset();}
  M.Refresh();ActiveTerminal=nullptr;
 }
}
void AEmberPawn::CalcCamera(float Dt,FMinimalViewInfo& View)
{
 Super::CalcCamera(Dt,View);
 if(!ActiveTerminal)return;
 const auto* Camera=ActiveTerminal->CameraInteractionPoint.Get();
 const FVector Eyes=GetActorLocation()+FVector(0,0,64);
 const float T=TerminalBlend;
 const float Approach=FMath::SmoothStep(.57f,1.f,T);
 FVector Target=Camera->GetComponentLocation();
 const float Tilt=ActiveTerminal->Paper?FMath::Square(FMath::Sin(PI*FMath::Clamp((ActiveTerminal->PrintTime-.55f)/1.25f,0.f,1.f))):0.f;
 Target.Z-=Tilt*31;
 View.Location=FMath::Lerp(FMath::Lerp(View.Location,Eyes,FMath::SmoothStep(0.f,.57f,T)),Target,Approach);
 FRotator Look=Camera->GetComponentRotation();Look.Pitch-=Tilt*11;
 View.Rotation=FQuat::Slerp(View.Rotation.Quaternion(),Look.Quaternion(),FMath::SmoothStep(.18f,.95f,T)).Rotator();
 int32 W=0,H=0;
 if(auto* PC=Cast<APlayerController>(Controller))PC->GetViewportSize(W,H);
 const float Aspect=H>0?float(W)/H:1.7778f;
 View.FOV=FMath::Lerp(View.FOV,FMath::RadiansToDegrees(2.f*FMath::Atan(.55f*FMath::Max(.5625f,Aspect))),Approach);
}
