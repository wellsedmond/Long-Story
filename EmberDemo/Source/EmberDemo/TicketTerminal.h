#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "GameFramework/SaveGame.h"
#include "Blueprint/UserWidget.h"
#include "TicketTerminal.generated.h"

// Optional designer subclasses. The native implementation also works in a clean checkout.
template<typename T>
UClass* ArenaClass(const TCHAR* Name)
{
 const FString Path=FString::Printf(TEXT("/Game/Long/Tickets/%s.%s_C"),Name,Name);
 if(auto* Asset=LoadClass<T>(nullptr,*Path,nullptr,LOAD_NoWarn))return Asset;
 return T::StaticClass();
}

class AEmberPawn;
class ATicketTerminal;
class UWidgetComponent;
class UButton;
class UTextBlock;
class UBoxComponent;

UCLASS()
class EMBERDEMO_API UArenaPassSave : public USaveGame
{
 GENERATED_BODY()
public:
 UPROPERTY() int32 Credits=30000;
 UPROPERTY() int32 BalanceVersion=0;
 UPROPERTY() int32 State=0;
 UPROPERTY() int32 Sector=INDEX_NONE;
};

UCLASS(Blueprintable)
class EMBERDEMO_API AArenaTicket : public AActor
{
 GENERATED_BODY()
public:
 AArenaTicket();
 UPROPERTY(BlueprintReadOnly) bool bUsed=false;
};

UCLASS(Blueprintable)
class EMBERDEMO_API UArenaTerminalWidget : public UUserWidget
{
 GENERATED_BODY()
public:
 TWeakObjectPtr<ATicketTerminal> Terminal;
 void Refresh();
protected:
 virtual TSharedRef<SWidget> RebuildWidget() override;
private:
 UPROPERTY() TObjectPtr<UTextBlock> TimeLabel;
 UPROPERTY() TObjectPtr<UTextBlock> DateLabel;
 UPROPERTY() TObjectPtr<UTextBlock> Status;
 UPROPERTY() TObjectPtr<UTextBlock> Price;
 UPROPERTY() TObjectPtr<UButton> Arena;
 UPROPERTY() TObjectPtr<UButton> Match;
 UFUNCTION() void BuyArena();
 UFUNCTION() void BuyMatch();
};

UCLASS()
class EMBERDEMO_API UMerchTerminalWidget : public UArenaTerminalWidget
{
 GENERATED_BODY()
};

UCLASS(Blueprintable)
class EMBERDEMO_API ATicketTerminal : public AActor
{
 GENERATED_BODY()
public:
 ATicketTerminal();
 bool bShop=false;
 virtual void BeginPlay() override;
 virtual void Tick(float Dt) override;
 UPROPERTY(VisibleAnywhere) TObjectPtr<USceneComponent> CameraInteractionPoint;
 UPROPERTY(VisibleAnywhere) TObjectPtr<UWidgetComponent> Display;
 UPROPERTY(VisibleAnywhere) TObjectPtr<class UPointLightComponent> LED;
 UPROPERTY(VisibleAnywhere) TObjectPtr<class UProceduralMeshComponent> Cabinet;
 UPROPERTY() TObjectPtr<AArenaTicket> Paper;
 TWeakObjectPtr<AEmberPawn> User;
 float PrintTime=0;
 double NextTap=0;
 FString Message;
 bool IsNear(const FVector& Where) const;
 void Tap(bool bMatch);
 void Refresh();
 void ActivateScreen();
 int64 Minute=INDEX_NONE;
};

UCLASS(Blueprintable)
class EMBERDEMO_API AArenaTurnstile : public AActor
{
 GENERATED_BODY()
public:
 AArenaTurnstile();
 virtual void Tick(float Dt) override;
 UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Barrier;
 UPROPERTY(VisibleAnywhere) TObjectPtr<UBoxComponent> LaneBlock;
 UPROPERTY(VisibleAnywhere) TObjectPtr<class UPointLightComponent> Indicator;
 int32 Sector=0;
 float Open=0;
 bool bUnlocked=false;
 bool IsNear(const FVector& Where) const;
 void Scan(AEmberPawn* Hero);
};
