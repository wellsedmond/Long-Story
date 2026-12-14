#pragma once
#include "CoreMinimal.h"

class UProceduralMeshComponent;
class UMaterialInterface;
class ATicketTerminal;

namespace LongMerch
{
    void Install(UProceduralMeshComponent* Park, UMaterialInterface* VertexMaterial, TArray<TObjectPtr<ATicketTerminal>>& Terminals);
}
