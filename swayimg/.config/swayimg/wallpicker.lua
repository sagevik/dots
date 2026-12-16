-- Config for wallpaper picker using Swayimg.

-- General config
swayimg.mode = "gallery"                                        -- mode at startup
swayimg.antialiasing = true                                     -- anti-aliasing
swayimg.decoration = false                                      -- window title/buttons/borders
swayimg.overlay = false                                         -- window overlay mode

-- Image list configuration
swayimg.imagelist.recursive = false                             -- recursive directory reading
swayimg.imagelist.adjacent = false                              -- add adjacent files from same dir

-- bind Escape key for exit
swayimg.viewer.on_key("Escape", function() swayimg.exit() end)

-- Viewer mode
swayimg.viewer.default_scale = "optimal"                        -- default image scale
swayimg.viewer.default_position = "center"                      -- default image position
swayimg.viewer.drag_button = "MouseLeft"                        -- mouse button to drag image
swayimg.viewer.set_window_background(0xff000000)                -- window background color
swayimg.viewer.set_image_chessboard(20, 0xff333333, 0xff4c4c4c) -- chessboard
swayimg.viewer.autopos = "center"                               -- enable automatic centering
swayimg.viewer.loop = true                                      -- enable image list loop mode
swayimg.viewer.preload = 2                                      -- number of images to preload
swayimg.viewer.text = {
  topleft = { "" },                                             -- top left text block scheme
  topright = { "" },                                            -- top right text block scheme
  bottomleft = { "" },                                          -- bottom left text block scheme
  bottomright = { "" }                                          -- bottom left text block scheme
}

swayimg.viewer.on_key("l", function() swayimg.viewer.open("next") end)
swayimg.viewer.on_key("h", function() swayimg.viewer.open("prev") end)
swayimg.viewer.on_key("w", function()
  local image = swayimg.viewer.get_image()
  print(image.path)
  swayimg.exit()
end)

-- Gallery mode
swayimg.gallery.aspect = "fill"                                 -- thumbnail aspect ratio
swayimg.gallery.thumb_size = 200                                -- thumbnail size in pixels
swayimg.gallery.padding_size = 5                                -- padding between thumbnails
swayimg.gallery.border_size = 2                                 -- border size for selected thumbnail
swayimg.gallery.border_color = 0xfff3b37c                       -- border color for selected thumbnail
swayimg.gallery.selected_scale = 1.2                            -- scale for selected thumbnail
swayimg.gallery.selected_color = 0xff404040                     -- background color for selected thumbnail
swayimg.gallery.unselected_color = 0xff202020                   -- background color for unselected thumbnail
swayimg.gallery.window_color = 0xff000000                       -- window background color
swayimg.gallery.cache = 100                                     -- number of thumbnails stored in memory
swayimg.gallery.preload = true                                  -- preloading invisible thumbnails
swayimg.gallery.pstore = true                                   -- enable persistent storage for thumbnails
swayimg.gallery.text = {
  topleft = { "" },                                             -- top left text block scheme
  topright = { "" },                                            -- top right text block scheme
}

-- bind hjkl to select thumbnail to the left, down, up, right
swayimg.gallery.on_key("h", function() swayimg.gallery.select("left") end)
swayimg.gallery.on_key("j", function() swayimg.gallery.select("down") end)
swayimg.gallery.on_key("k", function() swayimg.gallery.select("up") end)
swayimg.gallery.on_key("l", function() swayimg.gallery.select("right") end)
-- bind w in gallery to return path and exit
swayimg.gallery.on_key("w", function()
  local image = swayimg.gallery.get_image()
  print(image.path)
  swayimg.exit()
end)

-- set a custom window title in gallery mode
swayimg.gallery.on_image_change(function()
  swayimg.title = "Wallpaper picker"
end)

swayimg.gallery.on_key("Return", function()
  swayimg.mode = "viewer"
end)

swayimg.gallery.on_key("plus", function()
  local size = swayimg.gallery.thumb_size
  swayimg.gallery.thumb_size = size + 20
end)

swayimg.gallery.on_key("minus", function()
  local size = swayimg.gallery.thumb_size
  swayimg.gallery.thumb_size = size - 20
end)
