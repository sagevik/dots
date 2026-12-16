-- Config for Swayimg.
-- This file contains the default configuration used by the application.

-- The viewer searches for the config file in the following locations:
-- 1. $XDG_CONFIG_HOME/swayimg/init.lua
-- 2. $HOME/.config/swayimg/init.lua
-- 3. $XDG_CONFIG_DIRS/swayimg/init.lua
-- 4. /etc/xdg/swayimg/init.lua

----------------------------------------------------------------
-- General config
----------------------------------------------------------------
swayimg.mode = "viewer"                                         -- mode at startup
swayimg.antialiasing = true                                     -- anti-aliasing
swayimg.decoration = false                                      -- window title/buttons/borders
swayimg.overlay = false                                         -- window overlay mode
swayimg.set_dnd_button = "MouseRight"                           -- drag-and-drop mouse button

----------------------------------------------------------------
-- Image list configuration
----------------------------------------------------------------
swayimg.imagelist.order = "numeric"                             -- list order
swayimg.imagelist.reverse = false                               -- reverse order
swayimg.imagelist.recursive = false                             -- recursive directory reading
swayimg.imagelist.adjacent = false                              -- add adjacent files from same dir

----------------------------------------------------------------
-- Text overlay configuration
----------------------------------------------------------------
swayimg.text.font = "Hack Bold"                                 -- font name
swayimg.text.size = 20                                          -- font size in pixels
-- swayimg.text.set_spacing(0)                                     -- line spacing
swayimg.text.padding = 10                                       -- padding from window edge
swayimg.text.color = 0xffb3b3b3                                 -- foreground text color
swayimg.text.background = 0x00000000                            -- text background color
swayimg.text.shadow = 0x0d000000                                -- text shadow color
swayimg.text.timeout = 5                                        -- layer hide timeout
swayimg.text.status_timeout = 3                                 -- status message hide timeout

----------------------------------------------------------------
-- Image viewer mode
----------------------------------------------------------------
swayimg.viewer.default_scale = "optimal"                        -- default image scale
swayimg.viewer.default_position = "center"                      -- default image position
swayimg.viewer.drag_button = "MouseLeft"                        -- mouse button to drag image
swayimg.viewer.set_window_background(0xff000000)                -- window background color
swayimg.viewer.set_image_chessboard(20, 0xff333333, 0xff4c4c4c) -- chessboard
swayimg.viewer.autopos = "center"                                -- enable automatic centering
swayimg.viewer.loop = true                                      -- enable image list loop mode
swayimg.viewer.preload = 2                                      -- number of images to preload
-- swayimg.viewer.limit_history(1)                                 -- number of the history cache
swayimg.viewer.mark_color = 0xff808080                          -- mark icon color
swayimg.viewer.text = {
  topleft = {                                                   -- top left text block scheme
    "File: {name}",
    "Format: {format}",
    "File size: {sizehr}",
    "File time: {time}",
    "EXIF date: {meta.Exif.Photo.DateTimeOriginal}",
    "EXIF camera: {meta.Exif.Image.Model}"
  },
 topright = {                                                   -- top right text block scheme
    "Image: {list.index} of {list.total}",
    "Frame: {frame.index} of {frame.total}",
    "Size: {frame.width}x{frame.height}"
  },
  bottomleft = {                                                -- bottom left text block scheme
    "Scale: {scale}"
  }
}


----------------------------------------------------------------
-- Slide show mode, same config as for viewer mode with the following defaults:
----------------------------------------------------------------
swayimg.slideshow.timeout = 5                                  -- timeout to switch image
swayimg.slideshow.default_scale = "fit"                        -- default image scale
swayimg.slideshow.set_window_background("auto")                -- window background mode
-- swayimg.slideshow.limit_history(0)                          -- number of the history cache
swayimg.slideshow.text = {
  topleft = { "{name}" }                                       -- top left text block scheme
}

----------------------------------------------------------------
-- Gallery mode
----------------------------------------------------------------
swayimg.gallery.aspect = "fill"                                -- thumbnail aspect ratio
swayimg.gallery.thumb_size = 200                               -- thumbnail size in pixels
swayimg.gallery.padding_size = 5                               -- padding between thumbnails
swayimg.gallery.border_size = 2                                -- border size for selected thumbnail
swayimg.gallery.border_color = 0xfff3b37c                      -- border color for selected thumbnail
swayimg.gallery.selected_scale = 1.2                           -- scale for selected thumbnail
swayimg.gallery.selected_color = 0xff404040                    -- background color for selected thumbnail
swayimg.gallery.unselected_color = 0xff202020                  -- background color for unselected thumbnail
swayimg.gallery.window_color = 0xff000000                      -- window background color
swayimg.gallery.cache = 100                                    -- number of thumbnails stored in memory
swayimg.gallery.preload = false                                -- preloading invisible thumbnails
swayimg.gallery.pstore = false                                 -- enable persistent storage for thumbnails
swayimg.gallery.text = {
  topleft = {                                                  -- top left text block scheme
    "File: {name}"
  },
  topright = {                                                 -- top right text block scheme
    "{list.index} of {list.total}"
  },
  bottomleft = {
    "Gallery"
  }
}

----------------------------------------------------------------
-- Viewer key and mouse bindings
----------------------------------------------------------------
swayimg.viewer.on_key("q", function()
  swayimg.exit()
end)
swayimg.viewer.on_key("Escape", function()
  swayimg.exit()
end)
swayimg.viewer.on_key("Shift-t", function()
  if swayimg.text.visible() then
    swayimg.text.set_timeout(3)
    swayimg.text.hide()
  else
    swayimg.text.set_timeout(0)
    swayimg.text.show()
  end
end)
-- bind shift+hjkl to move the image to the in any direction by 1/10 of the application window size
swayimg.viewer.on_key("Shift-h", function()
  local wnd = swayimg.get_window_size()
  local pos = swayimg.viewer.get_position()
  swayimg.viewer.set_abs_position(math.floor(pos.x + wnd.width / 10), pos.y);
end)
swayimg.viewer.on_key("Shift-j", function()
  local wnd = swayimg.get_window_size()
  local pos = swayimg.viewer.get_position()
  swayimg.viewer.set_abs_position(pos.x, math.floor(pos.y - wnd.height / 10));
end)
swayimg.viewer.on_key("Shift-k", function()
  local wnd = swayimg.get_window_size()
  local pos = swayimg.viewer.get_position()
  swayimg.viewer.set_abs_position(pos.x, math.floor(pos.y + wnd.height / 10));
end)
swayimg.viewer.on_key("Shift-l", function()
  local wnd = swayimg.get_window_size()
  local pos = swayimg.viewer.get_position()
  swayimg.viewer.set_abs_position(math.floor(pos.x - wnd.width / 10), pos.y);
end)

-- bind mouse scroll with Ctrl to zoom in the image
-- bind mouse scroll with Shift to pan left/right in the image
local PAN_STEP = 100  -- px per unit of scroll delta

swayimg.viewer.on_scroll(function(kmods, horizontal, vertical)
  if kmods == "Ctrl" then
    -- zoom at mouse pointer
    if vertical ~= 0 then
      local pos = swayimg.get_mouse_pos()
      local scale = swayimg.viewer.scale
      -- Wayland: vertical > 0 = wheel down = zoom out
      local factor = vertical < 0 and 1.1 or (1 / 1.1)
      swayimg.viewer.set_abs_scale(scale * factor, pos.x, pos.y)
    end
  elseif kmods == "Shift" then
    -- shift+scroll for horizontal pan
    local p = swayimg.viewer.get_position()
    swayimg.viewer.set_abs_position(p.x + math.floor(vertical * PAN_STEP), p.y)
  else
    -- vertical pan; tilt wheel / touchpad: horizontal pan
    local p = swayimg.viewer.get_position()
    swayimg.viewer.set_abs_position(p.x + math.floor(horizontal * PAN_STEP),
                                    p.y + math.floor(vertical * PAN_STEP))
  end
end)

swayimg.viewer.on_key("l", function()
  swayimg.viewer.open("next")
end)
swayimg.viewer.on_key("Ctrl-l", function()
  swayimg.viewer.open("last")
end)
swayimg.viewer.on_key("h", function()
  swayimg.viewer.open("prev")
end)
swayimg.viewer.on_key("Ctrl-h", function()
  swayimg.viewer.open("first")
end)
swayimg.viewer.on_key("plus", function()
  local scale = swayimg.viewer.scale
  scale = scale + scale / 10
  swayimg.viewer.set_abs_scale(scale);
end)
swayimg.viewer.on_key("minus", function()
  local scale = swayimg.viewer.scale
  scale = scale - scale / 10
  swayimg.viewer.set_abs_scale(scale);
end)
swayimg.viewer.on_key("a", function()
  swayimg.viewer.set_fix_scale("optimal");
end)
swayimg.viewer.on_key("r", function()
  swayimg.viewer.rotate(90);
end)
swayimg.viewer.on_key("Shift-r", function()
  swayimg.viewer.rotate(270);
end)

-- Duplicate image in viewer and gallery modes
swayimg.viewer.on_key("Shift-d", function()
  local image = swayimg.viewer.get_image()
  local dest = image.path:gsub("(%.[^.]+)$", "_copy%1")
  os.execute(string.format("cp %q %q", image.path, dest))
  swayimg.text.size = 40
  swayimg.text.status = "Copied to: " .. dest
  swayimg.text.size = 20
end)

-- bind the Delete key in viewer show mode to delete the current file and display a status message
swayimg.viewer.on_key("Delete", function()
  local image = swayimg.viewer.get_image()
  os.execute("trash-put '" .. image.path .. "'")
  swayimg.text.size = 40                 -- font size in pixels
  swayimg.text.status = "File "..image.path.." deleted"
  swayimg.text.size = 20                 -- font size in pixels
end)

local function shquote(s)
  return "'" .. (s:gsub("'", "'\\''")) .. "'"
end

local function spawn(cmd)
  os.execute("setsid -f " .. cmd .. " </dev/null >/dev/null 2>&1")
end

local function launch(fmt)
  return function()
    local q = shquote(swayimg.viewer.get_image().path)
    spawn((fmt:gsub("{}", function() return q end)))
    swayimg.exit()
  end
end

swayimg.viewer.on_key("e",       launch("photocraft {}"))
swayimg.viewer.on_key("Shift-a", launch("satty --filename {} --output-filename {} --early-exit"))

----------------------------------------------------------------
-- Gallery key and mouse bindings
----------------------------------------------------------------

-- bind Enter key to open image in viewer
swayimg.gallery.on_key("Return", function()
  swayimg.mode = "viewer"
end)
-- bind hjkl to select thumbnail to the left, down, up, right
swayimg.gallery.on_key("h", function()
  swayimg.gallery.select("left")
end)
swayimg.gallery.on_key("Shift-h", function()
  swayimg.gallery.select("first")
end)
swayimg.gallery.on_key("j", function()
  swayimg.gallery.select("down")
end)
swayimg.gallery.on_key("Shift-j", function()
  swayimg.gallery.select("pgdown")
end)
swayimg.gallery.on_key("k", function()
  swayimg.gallery.select("up")
end)
swayimg.gallery.on_key("Shift-k", function()
  swayimg.gallery.select("pgup")
end)
swayimg.gallery.on_key("l", function()
  swayimg.gallery.select("right")
end)
swayimg.gallery.on_key("Shift-l", function()
  swayimg.gallery.select("last")
end)
-- bind w in gallery to return path and exit
swayimg.gallery.on_key("w", function()
  local image = swayimg.gallery.get_image()
  print(image.path)
  swayimg.exit()
end)

swayimg.gallery.on_key("q", function()
  swayimg.exit()
end)
swayimg.gallery.on_key("Escape", function()
  swayimg.exit()
end)

swayimg.gallery.on_key("Delete", function()
  local image = swayimg.gallery.get_image()
  os.execute("trash-put '" .. image.path .. "'")
  swayimg.text.size = 40                 -- font size in pixels
  swayimg.text.status = "File "..image.path.." deleted"
  swayimg.text.size = 20                 -- font size in pixels
end)

swayimg.gallery.on_key("Shift-d", function()
  local image = swayimg.gallery.get_image()
  local dest = image.path:gsub("(%.[^.]+)$", "_copy%1")
  os.execute(string.format("cp %q %q", image.path, dest))
  swayimg.text.size = 40
  swayimg.text.status = "Copied to: " .. dest
  swayimg.text.size = 20
end)

-- set a custom window title in gallery mode
swayimg.gallery.on_image_change(function()
  local image = swayimg.gallery.get_image()
  swayimg.title = "Gallery: "..image.path
  -- swayimg.set_title("Gallery: "..image.path)
end)

-- print paths to all marked files by pressing Ctrl-p in gallery mode
swayimg.gallery.on_key("Ctrl-p", function()
  local entries = swayimg.imagelist.get()
  for _, entry in ipairs(entries) do
    if entry.mark then
        print(entry.path)
    end
  end
end)

-- Zoom in gallery mode
swayimg.gallery.on_key("plus", function()
  local size = swayimg.gallery.thumb_size
  swayimg.gallery.thumb_size = size + 20
end)

swayimg.gallery.on_key("minus", function()
  local size = swayimg.gallery.thumb_size
  swayimg.gallery.thumb_size = size - 20
end)
swayimg.gallery.on_key("a", function()
  swayimg.gallery.thumb_size = 200                 -- thumbnail size in pixels
end)

swayimg.gallery.on_key("e", function()
  local image = swayimg.gallery.get_image()
  os.execute(string.format("gimp %q &", image.path))
  swayimg.exit()
end)

