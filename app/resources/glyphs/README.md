# Program glyphs

These are Rex for Mac's program glyphs, the ones it shows on tabs and pane headers. They come from the `SuperBlockIcons` asset catalog in Rex.app and are regenerated with:

```sh
uv run --no-project --with pyliblzfse python -I scripts/import-rex-glyphs.py \
    /path/to/Rex.app/Contents/Resources/SuperBlockIcons_SuperBlockIcons.bundle/Contents/Resources/Assets.car
```

The script only reads the catalog. Glyphs drawn in one color go into `app/qml/Glyphs.js` as templates the app tints; the rest land here as SVG files.

The artwork is Superlogical's, and most glyphs are other companies' marks. Sort out permission with Superlogical before this ships anywhere public.
