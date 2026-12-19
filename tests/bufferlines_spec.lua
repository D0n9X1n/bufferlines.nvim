local utils = require("tests.utils")

describe("Bufferlines tests:", function()
  vim.opt.swapfile = false
  vim.opt.hidden = true
  vim.opt.termguicolors = true

  local bufferlines
  local state ---@module "bufferlines.state"
  local icons ---@module "nvim-web-devicons"
  local config ---@module "bufferlines.config"

  before_each(function()
    package.loaded["bufferlines"] = nil
    package.loaded["bufferlines.state"] = nil
    package.loaded["nvim-web-devicons"] = nil
    -- dependent modules need to also be reset as
    -- they keep track of state themselves now
    package.loaded["bufferlines.config"] = nil
    package.loaded["bufferlines.commands"] = nil
    bufferlines = require("bufferlines")
    state = require("bufferlines.state")
    config = require("bufferlines.config")
    icons = require("nvim-web-devicons")
    icons.setup({ default = true })
  end)

  after_each(function() vim.cmd("silent %bwipeout!") end)

  describe("render buffer - ", function()
    it("should create corresponding buffers in state", function()
      bufferlines.setup()
      vim.cmd("edit test-1.txt")
      vim.cmd("edit test-2.txt")
      local tabline = nvim_bufferlines()
      assert.truthy(tabline)
      assert.is.equal(#state.components, 2)
    end)

    it("should allow configuring the indicator icon", function()
      local icon = "R"
      bufferlines.setup({
        options = {
          indicator = { icon = { icon } },
        },
      })
      vim.cmd("edit test.txt")
      local tabline = nvim_bufferlines()
      assert.truthy(tabline)
      assert.is_truthy(tabline:match(icon))
    end)

    it("should allow specifying how icons are fetched", function()
      local icon = "Q"
      bufferlines.setup({
        options = {
          get_element_icon = function() return icon end,
        },
      })
      vim.cmd("edit test.txt")
      local tabline = nvim_bufferlines()
      assert.truthy(tabline)
      assert.is_truthy(tabline:match(icon))
    end)

    it("should allow formatting names", function()
      bufferlines.setup({
        options = {
          name_formatter = function(buf)
            if buf.path:match("test.txt") then return "TEST" end
          end,
        },
      })
      vim.cmd("edit test.txt")
      local tabline = nvim_bufferlines()
      assert.truthy(tabline)
      assert.truthy(tabline:match("TEST"))
    end)
  end)

  describe("Snapshots - ", function()
    local snapshots = {
      "       a.txt       ▕       b.txt       ▕▎      c.txt       ",
      "        a.txt       ▕        b.txt       ▕▎       c.txt       ",
      "       a.txt              b.txt              c.txt       ",
    }
    it("should add correct padding if close icons are present", function()
      bufferlines.setup({ options = { get_element_icon = function() return "" end } })
      vim.cmd("file! a.txt")
      vim.cmd("edit b.txt")
      vim.cmd("edit c.txt")
      local tabline, components = nvim_bufferlines()
      assert.is_truthy(tabline)
      local snapshot = utils.tabline_from_components(components)
      assert.is_equal(snapshot, snapshots[1])
    end)

    it("should add correct padding if close icons are absent", function()
      bufferlines.setup({
        options = {
          get_element_icon = function() return "" end,
          show_buffer_close_icons = false,
        },
      })
      vim.cmd("file! a.txt")
      vim.cmd("edit b.txt")
      vim.cmd("edit c.txt")
      local tabline, components = nvim_bufferlines()
      assert.is_truthy(tabline)
      local snapshot = utils.tabline_from_components(components)
      assert.is_equal(snapshot, snapshots[2])
    end)
    it("should show the correct separators", function()
      bufferlines.setup({
        options = {
          get_element_icon = function() return "" end,
          separator_style = "slant",
        },
      })
      vim.cmd("file! a.txt")
      vim.cmd("edit b.txt")
      vim.cmd("edit c.txt")
      local tabline, components = nvim_bufferlines()
      assert.is_truthy(tabline)
      local snapshot = utils.tabline_from_components(components)
      assert.is_equal(snapshot, snapshots[3])
    end)

    it("should show a default icon if specified", function()
      bufferlines.setup({})
      vim.cmd("edit test.rrj")
      local _, components = nvim_bufferlines()
      local snapshot = utils.tabline_from_components(components)
      local icon = icons.get_icon("")
      assert.is_true(snapshot:match(icon) ~= nil)
    end)
  end)

  describe("clicking - ", function()
    it("should left handle mouse clicks correctly", function()
      local bufnum = vim.api.nvim_get_current_buf()
      bufferlines.setup({
        options = {
          left_mouse_command = "vertical sbuffer %d",
        },
      })
      ___bufferlines_private.handle_click(bufnum, nil, "l")
      assert.is_true(vim.wait(1000, function() return #vim.api.nvim_list_wins() == 2 end, 5))
      assert.is_equal(#vim.api.nvim_list_wins(), 2)
    end)

    it("should middle handle mouse clicks correctly", function()
      local bufnum = vim.api.nvim_get_current_buf()
      bufferlines.setup({
        options = {
          middle_mouse_command = function(bufid) vim.bo[bufid].filetype = "test" end,
        },
      })
      ___bufferlines_private.handle_click(bufnum, nil, "m")
      assert.is_equal(vim.bo[bufnum].filetype, "test")
    end)

    it("should right handle mouse clicks correctly", function()
      local bufnum = vim.api.nvim_get_current_buf()
      bufferlines.setup({
        options = {
          right_mouse_command = "setfiletype egg",
        },
      })
      ___bufferlines_private.handle_click(bufnum, nil, "r")
      assert.is_true(vim.wait(1000, function() return vim.bo.filetype == "egg" end, 5))
      assert.is_equal(vim.bo.filetype, "egg")
    end)

    it("should handle close click correctly", function()
      local bufnum = vim.api.nvim_get_current_buf()
      local count = 1
      local expected = bufnum + count
      bufferlines.setup({
        options = {
          close_command = function(bufid) count = count + bufid end,
        },
      })
      ___bufferlines_private.handle_close(bufnum)
      assert.is_equal(count, expected)
    end)
  end)

  -- FIXME: nvim_bufferlines() needs to be manually called
  describe("commands - ", function()
    it("should close buffers to the right of the current buffer", function()
      bufferlines.setup({
        options = {
          close_command = function(bufid) vim.api.nvim_buf_delete(bufid, { force = true }) end,
        },
      })
      vim.cmd("file! a.txt")
      vim.cmd("edit b.txt")
      vim.cmd("edit c.txt")
      vim.cmd("edit d.txt")
      vim.cmd("edit e.txt")
      nvim_bufferlines()

      vim.cmd("edit c.txt")
      bufferlines.close_in_direction("right")
      local bufs = vim.api.nvim_list_bufs()
      assert.is_equal(3, #bufs)
    end)

    it("should close buffers to the left of the current buffer", function()
      bufferlines.setup({
        options = {
          close_command = function(bufid) vim.api.nvim_buf_delete(bufid, { force = true }) end,
        },
      })
      vim.cmd("edit! a.txt")
      vim.cmd("edit b.txt")
      vim.cmd("edit c.txt")
      vim.cmd("edit d.txt")
      vim.cmd("edit e.txt")
      nvim_bufferlines()

      assert.is.equal(5, #state.components)

      local bufs = vim.api.nvim_list_bufs()
      assert.is_equal(5, #bufs)
      bufferlines.close_in_direction("left")
      bufs = vim.api.nvim_list_bufs()
      assert.is_equal(1, #bufs)
    end)
  end)

  describe("color_modified_name - ", function()
    local function name_hl(tabline, name)
      return tabline:match("%%#([%w_]+)#" .. vim.pesc(name))
    end

    local function modify(text) vim.api.nvim_buf_set_lines(0, 0, -1, false, { text or "changed" }) end

    it("should keep the buffer highlight on modified names by default", function()
      bufferlines.setup()
      vim.cmd("edit mod-default.txt")
      modify()
      assert.equal("BufferLinesBufferSelected", name_hl(nvim_bufferlines(), "mod-default.txt"))
    end)

    it("should color selected, visible and hidden modified names with their modified highlight", function()
      bufferlines.setup({ options = { color_modified_name = true } })
      vim.cmd("edit mod-hidden.txt")
      modify()
      vim.cmd("edit mod-visible.txt")
      modify()
      vim.cmd("vsplit mod-selected.txt")
      modify()
      local tabline = nvim_bufferlines()
      assert.equal("BufferLinesModifiedSelected", name_hl(tabline, "mod-selected.txt"))
      assert.equal("BufferLinesModifiedVisible", name_hl(tabline, "mod-visible.txt"))
      assert.equal("BufferLinesModified", name_hl(tabline, "mod-hidden.txt"))
    end)

    it("should restore the buffer highlight once the buffer is saved", function()
      bufferlines.setup({ options = { color_modified_name = true } })
      vim.cmd("edit mod-saved.txt")
      modify()
      assert.equal("BufferLinesModifiedSelected", name_hl(nvim_bufferlines(), "mod-saved.txt"))
      vim.bo.modified = false
      assert.equal("BufferLinesBufferSelected", name_hl(nvim_bufferlines(), "mod-saved.txt"))
    end)

    it("should win over diagnostic name highlights and keep the diagnostic count", function()
      bufferlines.setup({
        options = {
          color_modified_name = true,
          diagnostics = "nvim_lsp",
          diagnostics_indicator = function(count) return "#" .. count end,
        },
      })
      vim.cmd("edit mod-diag.txt")
      modify()
      local ns = vim.api.nvim_create_namespace("bufferlines_modified_test")
      vim.diagnostic.set(ns, 0, { { lnum = 0, col = 0, message = "boom", severity = vim.diagnostic.severity.ERROR } })
      local tabline = nvim_bufferlines()
      vim.diagnostic.reset(ns)
      assert.equal("BufferLinesModifiedSelected", name_hl(tabline, "mod-diag.txt"))
      assert.equal("BufferLinesErrorDiagnosticSelected", name_hl(tabline, "#1"))
    end)

    it("should keep diagnostic name highlights for unmodified buffers", function()
      bufferlines.setup({ options = { color_modified_name = true, diagnostics = "nvim_lsp" } })
      vim.cmd("edit clean-diag.txt")
      local ns = vim.api.nvim_create_namespace("bufferlines_modified_test")
      vim.diagnostic.set(ns, 0, { { lnum = 0, col = 0, message = "boom", severity = vim.diagnostic.severity.ERROR } })
      local tabline = nvim_bufferlines()
      vim.diagnostic.reset(ns)
      assert.equal("BufferLinesErrorSelected", name_hl(tabline, "clean-diag.txt"))
    end)

    it("should win over the pinned group icon highlight", function()
      bufferlines.setup({ options = { color_modified_name = true } })
      vim.cmd("edit mod-pinned.txt")
      nvim_bufferlines()
      require("bufferlines.groups").toggle_pin()
      modify()
      assert.equal("BufferLinesModifiedSelected", name_hl(nvim_bufferlines(), "mod-pinned.txt"))
    end)
  end)

  describe("Theme - ", function()
    it("should update the colors if the colorscheme changes", function()
      vim.cmd("colorscheme blue")

      local colors = require("bufferlines.colors")
      local blue_bg = colors.get_color({ name = "Normal", attribute = "bg" })
      local blue_fg = colors.get_color({ name = "Normal", attribute = "fg" })

      bufferlines.setup()

      assert.equal(config.highlights.buffer_selected.bg, blue_bg)
      assert.equal(config.highlights.buffer_selected.fg, blue_fg)

      vim.cmd("colorscheme desert")
      local desert_bg = colors.get_color({ name = "Normal", attribute = "bg" })
      local desert_fg = colors.get_color({ name = "Normal", attribute = "fg" })

      assert.equal(config.highlights.buffer_selected.bg, desert_bg)
      assert.equal(config.highlights.buffer_selected.fg, desert_fg)

      assert.not_equal(blue_bg, desert_bg)
    end)
  end)
end)
