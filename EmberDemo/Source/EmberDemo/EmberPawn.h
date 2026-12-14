#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "EmberPawn.generated.h"

UCLASS()
class EMBERDEMO_API AEmberHUD : public AHUD
{
 GENERATED_BODY()
public:
 virtual void DrawHUD() override;
};

UCLASS()
class EMBERDEMO_API AEmberMode : public AGameModeBase
{
 GENERATED_BODY()
public:
 AEmberMode();
 virtual void InitGame(const FString& Map,const FString& Options,FString& Error) override;
};

UCLASS()
class EMBERDEMO_API AEmberPawn : public ACharacter
{
 GENERATED_BODY()
public:
 AEmberPawn();
 friend class AEmberHUD;
 friend class ATicketTerminal;
 friend class AArenaTurnstile;
 virtual void CalcCamera(float Dt,FMinimalViewInfo& View) override;
 virtual void BeginPlay() override;
 virtual void Tick(float Dt) override;
 virtual void SetupPlayerInputComponent(UInputComponent* Input) override;
private:
 UPROPERTY()
 TObjectPtr<class UProceduralMeshComponent> Body;
 struct FEmberWeight{uint8 Joint[4];float Weight[4];};
 TArray<FEmberWeight> Weights;
 TArray<FVector> Base,Normal,Points,Normals;
 TArray<FColor> Colors;
 TArray<int32> Indices;
 TArray<float> Frames;
 float Palette[52*12]={};
 int32 Prev=-1;
 float Phase=0;
 bool Ready=false;
 UPROPERTY() TObjectPtr<class UBoxComponent> GateBlock;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> LeftDoor;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> RightDoor;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> Scanner;
 UPROPERTY() TObjectPtr<UBoxComponent> IceBlock;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> IceDoor;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> HomePanel;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> AwayPanel;
 UPROPERTY() TObjectPtr<UBoxComponent> HomeBlock;
 UPROPERTY() TObjectPtr<UBoxComponent> AwayBlock;
 bool HomeOpen=false,AwayOpen=false;
 float HomeT=0,AwayT=0;
 UPROPERTY() TArray<TObjectPtr<UProceduralMeshComponent>> ServiceDoors;
 UPROPERTY() TArray<TObjectPtr<UBoxComponent>> ServiceBlocks;
 TArray<int32> ServiceIds;
 bool ServiceOpen[4]={};
 float ServiceT[4]={};
 bool IceOpen=false;
 float IceSlide=0;
 UPROPERTY() TObjectPtr<UBoxComponent> TurnBlock;
 UPROPERTY() TArray<TObjectPtr<UProceduralMeshComponent>> Crowd;
 TArray<FVector> CrowdRest;
 UPROPERTY() TObjectPtr<class ATicketTerminal> ActiveTerminal;
 UPROPERTY() TObjectPtr<class ATicketTerminal> PendingTicket;
 UPROPERTY() TObjectPtr<class AArenaTicket> PassItem;
 UPROPERTY() TObjectPtr<class UWidgetInteractionComponent> Touch;
 UPROPERTY() TArray<TObjectPtr<class ATicketTerminal>> Terminals;
 UPROPERTY() TArray<TObjectPtr<class AArenaTurnstile>> Turnstiles;
 int32 UsedSector=INDEX_NONE;
 float TerminalBlend=0;
 bool LeavingTerminal=false;
 FVector StartPosition=FVector::ZeroVector;
 FRotator StartFacing=FRotator::ZeroRotator;
 void InstallTerminals();
 void UpdateTerminal(float Dt);
 void ExitTerminal();
 void PressDisplay();
 void ReleaseDisplay();
 void SaveTicket();
 ATicketTerminal* NearbyMachine() const;
 AArenaTurnstile* NearbyLane() const;
 int32 TicketState=0,Credits=1000;
 float ScanT=0,WalkTime=0,RollTime=0,MessageT=0;
 double FallHeight=0;
 FString Feedback;
 void MakePark();
 void Interact();
 void Grab();
 void ReleaseGrip();
 void UpdatePark(float Dt);
 bool RequestJump=false,Vaulting=false;
 float VaultT=0,VaultDuration=.75f;
 FVector VaultReach=FVector::ZeroVector,VaultOrigin=FVector::ZeroVector,VaultEnd=FVector::ZeroVector;
 double VaultTop=0;
 bool Fast=false,Grip=false,OnWall=false,Fatigued=false,OpenGate=false;
 float GateT=0,Energy=1,UpInput=0,AcrossInput=0;
 double SurfaceTop=0;
 FVector WallNormal=FVector::ZeroVector;
 UPROPERTY() TObjectPtr<class AMascotQuest> Mascot;
 float KickTime=0;
 bool bKickContact=false, bJournalOpen=false;
 bool MaskedInput() const;
 void Kick();
 void QuestJournal();
 void QuestChoice0();
 void QuestChoice1();
 void QuestChoice2();
 void ChooseQuest(int32 Choice);
 void Run();
 void Walk();
 void Forward(float V);
 void Right(float V);
};
