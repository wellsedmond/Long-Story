#include "MerchKiosk.h"
#include "CoreMinimal.h"
#include "TicketTerminal.h"
#include "Engine/World.h"
#include "Components/BoxComponent.h"
#include "Engine/Texture2D.h"
#include "GameFramework/Actor.h"
#include "ImageUtils.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "ProceduralMeshComponent.h"
#include "Serialization/MemoryReader.h"

namespace LongMerch
{
void Install(UProceduralMeshComponent* Park, UMaterialInterface* VertexMaterial, TArray<TObjectPtr<ATicketTerminal>>& Terminals)
{
    const FString Root = FPaths::ProjectContentDir() / TEXT("EmberData");
    TArray<uint8> MeshBytes, Poses;
    if (!FFileHelper::LoadFileToArray(MeshBytes, *(Root / TEXT("Merch.mesh"))) ||
        !FFileHelper::LoadFileToArray(Poses, *(Root / TEXT("Merch.sites"))) ||
        MeshBytes.Num() < 12 || Poses.Num() != 64) return;
    FMemoryReader Data(MeshBytes);
    int32 Num, Opaque, Glass;
    Data << Num << Opaque << Glass;
    if (Num <= 0 || Opaque <= 0 || Glass <= 0 || Opaque%3 || Glass%3 ||
        MeshBytes.Num() != 12 + 24LL*Num + 4LL*(int64(Opaque)+Glass)) return;
    TArray<FVector> P, N;
    TArray<FColor> Colors;
    TArray<FVector2D> UV;
    TArray<int32> I;
    P.Reserve(Num); N.Reserve(Num); Colors.Reserve(Num); UV.Reserve(Num);
    for (int32 J=0; J<Num; ++J)
    {
        float X,Y,Z;
        int8 Normal[4];
        uint16 U,V;
        uint8 R,G,B,A;
        Data << X << Y << Z;
        Data.Serialize(Normal,4);
        Data << U << V << R << G << B << A;
        P.Add(FVector(-Z,X,Y)*100.);
        N.Add(FVector(-Normal[2],Normal[0],Normal[1]).GetSafeNormal());
        Colors.Add(FLinearColor::FromSRGBColor(FColor(R,G,B,A)).ToFColor(false));
        UV.Add(FVector2D(U/65535.,V/65535.));
    }
    I.SetNumUninitialized(Opaque+Glass);
    Data.Serialize(I.GetData(),I.Num()*4);
    for (int32 Index:I) if (!P.IsValidIndex(Index)) return;
    // Keep the glass section compact instead of duplicating the full mesh.
    TArray<FVector> Pane, PaneN;
    TArray<FVector2D> PaneUV;
    TArray<int32> PaneIndices;
    for (int32 J=Opaque; J<I.Num(); ++J)
    {
        PaneIndices.Add(Pane.Add(P[I[J]]));
        PaneN.Add(N[I[J]]);
        PaneUV.Add(UV[I[J]]);
    }
    I.SetNum(Opaque);
    AActor* Owner=Park->GetOwner();
    UMaterialInterface* Surface=VertexMaterial;
    UMaterialInstanceDynamic* Window=nullptr;
    // UMG's packaged, two-sided pass-through shader accepts a runtime texture.
    if (auto* Base=LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough")))
    {
        if (auto* Atlas=FImageUtils::ImportFileAsTexture2D(Root / TEXT("Merch.jpg")))
        {
            auto* Print=UMaterialInstanceDynamic::Create(Base,Owner);
            Print->SetTextureParameterValue(TEXT("SlateUI"),Atlas);
            Print->SetVectorParameterValue(TEXT("TintColorAndOpacity"),FLinearColor::White);
            Surface=Print;
            Colors.Init(FColor::White,Num);
            Window=UMaterialInstanceDynamic::Create(Base,Owner);
            Window->SetTextureParameterValue(TEXT("SlateUI"),Atlas);
            Window->SetVectorParameterValue(TEXT("TintColorAndOpacity"),FLinearColor(.8f,.94f,1.f,.045f));
        }
    }
    FMemoryReader Sites(Poses);
    while (!Sites.AtEnd())
    {
        float X,Z,NX,NZ;
        Sites << X << Z << NX << NZ;
        auto* Shop=NewObject<UProceduralMeshComponent>(Owner);
        Shop->SetupAttachment(Park);
        Shop->SetRelativeLocationAndRotation(FVector(Z*100.,X*100.,363.5),FVector(NZ,NX,0).Rotation());
        Shop->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Shop->RegisterComponent();
        Shop->CreateMeshSection(0,P,I,N,UV,Colors,TArray<FProcMeshTangent>(),false);
        Shop->SetMaterial(0,Surface);
        if (Window)
        {
            Shop->CreateMeshSection(1,Pane,PaneIndices,PaneN,PaneUV,TArray<FColor>(),TArray<FProcMeshTangent>(),false);
            Shop->SetMaterial(1,Window);
        }
        auto Block=[Owner,Shop](FVector Center,FVector Extent)
        {
            auto* Box=NewObject<UBoxComponent>(Owner);
            Box->SetupAttachment(Shop);
            Box->SetRelativeLocation(Center);
            Box->InitBoxExtent(Extent);
            Box->SetCollisionProfileName(TEXT("BlockAll"));
            Box->RegisterComponent();
        };
        Block(FVector(73.5,0,114)*1.1,FVector(76.5,138,114)*1.1);
        Block(FVector(-9.5,-157,70)*1.1,FVector(17,28,70)*1.1);
        const FVector Center=Shop->GetComponentTransform().TransformPosition(FVector(30,210,87.5));
        const FTransform Pose((-Shop->GetForwardVector()).Rotation(),Center);
        if (auto* Machine=Owner->GetWorld()->SpawnActorDeferred<ATicketTerminal>(
            ATicketTerminal::StaticClass(),Pose,Owner,nullptr,ESpawnActorCollisionHandlingMethod::AlwaysSpawn))
        {
            Machine->bShop=true;
            Machine->FinishSpawning(Pose);
            Terminals.Add(Machine);
        }
    }
}
}
