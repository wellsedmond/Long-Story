"""Run once in the UE editor after compiling the EmberDemo module."""
import unreal

folder = '/Game/Long/Tickets'
tools = unreal.AssetToolsHelpers.get_asset_tools()
library = unreal.EditorAssetLibrary
library.make_directory(folder)
for name, parent in (
    ('BP_ArenaTicket', 'ArenaTicket'),
    ('BP_ArenaTurnstile', 'ArenaTurnstile'),
    ('WBP_TicketTerminal', 'ArenaTerminalWidget'),
    ('BP_TicketTerminal', 'TicketTerminal'),
):
    path = f'{folder}/{name}'
    base = unreal.load_class(None, f'/Script/EmberDemo.{parent}')
    if not base:
        raise RuntimeError(f'Compile EmberDemo before creating {name}')
    if library.does_asset_exist(path):
        unreal.log(f'Keeping existing asset {path}')
        continue
    widget = name.startswith('WBP_')
    factory = unreal.WidgetBlueprintFactory() if widget else unreal.BlueprintFactory()
    factory.set_editor_property('parent_class', base)
    asset = tools.create_asset(name,folder,unreal.WidgetBlueprint if widget else unreal.Blueprint,factory)
    if not asset:
        raise RuntimeError(f'Cannot create {path}')
    unreal.BlueprintEditorLibrary.compile_blueprint(asset)
    if not library.save_loaded_asset(asset,False):
        raise RuntimeError(f'Cannot save {path}')
