; Video cover on (MediaVideoCover=1): Media tells the video cover worker where
; the cover is and whether it may be covered (docs/handoffs/video-cover-plan.md).
; Nothing starts the worker yet.
[MeasureVideoCover]
Measure=Script
ScriptFile=#@#Modules\Media\VideoCover\VideoCoverWriter.lua
Group=ParallaxIdlePause
UpdateDivider=#MediaLegacyDivider#
