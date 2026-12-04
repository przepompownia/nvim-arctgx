local api = vim.api
local base = require('arctgx.base')
local keymap = require('arctgx.vim.abstractKeymap')
local config = {
  switchbuf = function (_, winnr) return winnr end,
}

require('arctgx.lazy').setupOnLoad('dap-view', {
  before = function () vim.cmd.packadd('nvim-dap-view') end,
  after = function () end,
  dependentModules = {'dap'},
})
require('arctgx.lazy').setupOnLoad('dap', {
  after = function ()
    local dv = require('dap-view')
    local dap = require('dap')
    local augroup = api.nvim_create_augroup('arctgx.dap-view', {clear = true})

    dv.setup({
      switchbuf = function (_, _)
        return config.switchbuf()
      end,
      keymaps = {
        scopes = {
          jump_to_parent = {'[[', '<Left>'},
        },
        hover = {
          jump_to_parent = {'[[', '<Left>'},
        },
      },
      hover = {border = 'single'},
      winbar = {
        default_section = 'scopes',
      },
      help = {border = 'single'},
      windows = {
        size = 0.3,
        terminal = {
          hide = {'php'},
        },
      },
      virtual_text = {
        enabled = true,
      },
    })
    dap.listeners.after.event_stopped['dap-view-config'] = function ()
      api.nvim_exec_autocmds('FileType', {
        group = augroup,
        pattern = vim.bo.ft,
      })
      dv.open()
    end
    -- dap.listeners.before.event_terminated['dap-view-config'] = function ()
    --   dv.close(true)
    -- end
    -- dap.listeners.before.event_exited['dap-view-config'] = function ()
    --   dv.close(true)
    -- end

    api.nvim_create_autocmd('User', {
      group = augroup,
      pattern = 'DAPClean',
      callback = function () dv.close() end,
    })

    local filetypes = vim.tbl_keys(require('arctgx.dap').getDeclaredConfigurations())
    filetypes[#filetypes + 1] = 'dap-view'

    local function watchExpression(expression)
      require('dap-view').add_expr(expression)
    end

    api.nvim_create_user_command('DAW', function (opts)
      watchExpression(opts.args)
    end, {nargs = 1, desc = 'dap-view: add expression to watch'})

    local function addKeymaps(buf)
      local opts = {silent = true, buffer = buf}
      keymap.set('x', 'debuggerAddToWatched', function ()
        watchExpression(base.getVisualSelection())
      end, opts)
      keymap.set('n', 'debuggerAddToWatched', function ()
        watchExpression(vim.fn.expand('<cexpr>'))
      end, opts)
      keymap.set('n', 'debuggerToggleVirtualText', function ()
        require('dap-view').virtual_text_toggle()
      end, opts)
      keymap.set({'n', 'v'}, 'debuggerEvalToFloat',
        function () require('dap-view').hover() end, opts)
      keymap.set({'n', 'v'}, 'debuggerEvalToFloatRepl',
        function () require('dap-view').hover(nil, nil, {context = 'repl'}) end, opts)
    end

    api.nvim_create_autocmd({'FileType'}, {
      pattern = filetypes,
      group = augroup,
      callback = function (event)
        addKeymaps(event.buf)
      end
    })

    vim.iter(api.nvim_list_bufs())
      :each(function (buf)
        if api.nvim_buf_is_loaded(buf) and vim.list_contains(filetypes, vim.bo[buf].filetype) then
          addKeymaps(buf)
        end
      end)
  end
})

return config
