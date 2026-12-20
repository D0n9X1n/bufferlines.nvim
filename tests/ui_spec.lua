---@diagnostic disable: need-check-nil
local utils = require("tests.utils")
local constants = require("bufferlines.constants")
local MockBuffer = utils.MockBuffer

describe("UI Tests", function()
  local ui ---@module 'bufferlines.ui'
  local config ---@module 'bufferlines.config'
  local state ---@module 'bufferlines.state'

  before_each(function()
    ui = utils.reload("bufferlines.ui")
    config = utils.reload("bufferlines.config")
    state = utils.reload("bufferlines.state")
  end)

  describe("Render tabline", function()
    it("should convert a list of segments to a tabline string", function()
      local components = {
        { text = "|", highlight = "BufferlinesIndicatorSelected" },
        { text = " ", highlight = "BufferlinesSelected" },
        {
          text = "buffer.txt",
          highlight = "BufferlinesSelected",
          attr = { extends = { { id = "example" } } },
        },
        ui.set_id({ text = " ", highlight = "BufferlinesExample" }, "example"),
        { text = "x", highlight = "BufferlinesCloseButton" },
      }
      local str = ui.to_tabline_str(components)
      assert.equal(
        "%#BufferlinesIndicatorSelected#|%#BufferlinesSelected# %#BufferlinesSelected#buffer.txt%#BufferlinesSelected# %#BufferlinesCloseButton#x",
        str
      )
    end)

    it("should not render an indicator if the style is underline", function()
      config.setup({ options = { indicator = { style = "underline" } } })
      config.apply()
      local result = ui.add_indicator({ tab = MockBuffer:new({}), highlights = {} })
      assert.is_truthy(result)
      assert.is_equal(result.text, " ")
    end)

    it("should render an indicator if the style is icon", function()
      config.setup({ highlights = { indicator_selected = { hl_group = "IndicatorSelected" } } })
      config.apply()
      local result = ui.add_indicator({ tab = MockBuffer:new({}), highlights = {} })
      assert.is_truthy(result)
      assert.is_equal(result.text, constants.indicator)
    end)

    it("should not truncate the tab name if disabled", function()
      config.setup({ options = { truncate_names = false } })
      config.apply()
      local segment = ui.get_name({
        tab = { name = "a_very_very_very_very_long_name_that_i_use.js", icon = "x" },
        current_highlights = {},
      })
      assert.is_equal(segment.text, "a_very_very_very_very_long_name_that_i_use.js")
    end)

    it("should truncate the tab name if enabled", function()
      config.setup({ options = { truncate_names = true } })
      config.apply()
      local segment = ui.get_name({
        tab = { name = "a_very_very_very_very_long_name_that_i_use.js", icon = "x" },
        current_highlights = {},
      })
      assert.is_equal(segment.text, "a_very_very_very_…")
    end)
  end)

  describe("Diagnostic indicator", function()
    local function render(vis)
      config.setup({
        options = {
          diagnostics = "nvim_lsp",
          diagnostics_indicator = function(_, _, counts) return ("W%d"):format(counts.warning) end,
        },
      })
      config.apply()
      local buf = MockBuffer:new({
        id = 1,
        name = "file.txt",
        _visiblity = vis,
        diagnostics = { count = 2, level = "warning", errors = { warning = 2 } },
      })
      local segments = ui.element({}, buf):component(1)
      local hls = require("bufferlines.highlights").for_element(buf)
      return segments, hls
    end

    it("widens the tab by the indicator plus one spacer", function()
      local function width(indicator)
        config.setup({ options = { diagnostics = "nvim_lsp", diagnostics_indicator = function() return indicator end } })
        config.apply()
        local buf = MockBuffer:new({
          id = 1,
          name = "file.txt",
          diagnostics = { count = 20, level = "warning", errors = { warning = 20 } },
        })
        return ui.element({}, buf).length
      end
      assert.equals(#"W20" + 1, width("W20") - width(""))
      assert.equals(#"E3" + 1, width("E3") - width(""))
    end)

    for name, vis in pairs(constants.visibility) do
      it("keeps the chip highlight off the spacer after it (" .. name .. ")", function()
        local segments, hls = render(vis)
        local str = ui.to_tabline_str(vim.deepcopy(segments))
        assert.is_truthy(str:find("#W2%#" .. hls.buffer .. "# ", 1, true), str)

        local entry = ui.multiline_entry({ id = 1, current = function() return false end }, segments)
        for index, run in ipairs(entry.runs) do
          if run.text == "W2" then
            assert.same(hls.warning_diagnostic, run.highlight)
            assert.same(" ", entry.runs[index + 1].text)
            assert.same(hls.buffer, entry.runs[index + 1].highlight)
            return
          end
        end
        error("diagnostic run not found")
      end)
    end
  end)

  describe("Hover events - ", function()
    it("should set the state with on hover of a tab", function()
      config.setup({ options = { hover = { reveal = { "close" } } } })
      config.apply()
      state.set({
        visible_components = {
          {
            id = 1,
            name = "file-1.text",
            length = 10,
          },
          {
            id = 2,
            name = "file-2.text",
            length = 15,
          },
        },
      })
      ui.on_hover_over(0, { cursor_pos = 12 })
      assert.is_truthy(state.hovered)
      assert.equal(state.hovered.id, 2)
    end)

    it("should remove the hovered item on mouse out", function()
      config.setup({ options = { hover = { reveal = { "close" } } } })
      config.apply()
      state.set({
        visible_components = {
          {
            id = 1,
            name = "file-1.text",
            length = 10,
          },
          {
            id = 2,
            name = "file-2.text",
            length = 15,
          },
        },
        hovered = {
          id = 2,
          name = "file-2.text",
          length = 15,
        },
      })
      ui.on_hover_out()
      assert.is_falsy(state.hovered)
    end)

    it("should not render a close icon if not hovered", function()
      config.setup({ options = { hover = { enabled = true, reveal = { "close" } } } })
      config.apply()
      local buf = MockBuffer:new({ id = 1, name = "file.txt", _is_current = false })
      local el = ui.element({}, buf)
      local segment = ui.to_tabline_str(el:component(1))
      assert.is_falsy(segment:match(config.options.buffer_close_icon))
    end)

    it("should render a close icon if hovered", function()
      config.setup({ options = { hover = { enabled = true, reveal = { "close" } } } })
      config.apply()
      local buf1 = MockBuffer:new({ id = 1, name = "file.txt", length = 10, _is_current = true })
      local buf2 = MockBuffer:new({
        id = 2,
        name = "next.txt",
        length = 10,
        _is_current = false,
        _is_visible = true,
      })
      state.set({ visible_components = { buf1, buf2 } })
      ui.on_hover_over(0, { cursor_pos = 5 })
      assert.equal(state.hovered, buf1)
      local b1 = ui.element({}, buf1)
      local b2 = ui.element({}, buf2)
      local s1 = ui.to_tabline_str(b1:component(1))
      assert.is_truthy(s1:match(config.options.buffer_close_icon))
      local s2 = ui.to_tabline_str(b2:component(1))
      assert.is_falsy(s2:match(config.options.buffer_close_icon))
    end)
  end)
end)
