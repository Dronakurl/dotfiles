local no_weak_machine = require("config.weakmachine")

local M = {
  {
    "nvim-mini/mini.diff",
    config = function()
      local diff = require("mini.diff")
      diff.setup({
        -- Disabled by default
        source = diff.gen_source.none(),
      })
    end,
  },
}

-- CodeCompanion configuration
-- Only enable on machines with sufficient resources
if no_weak_machine then
  table.insert(M, {
    "olimorris/codecompanion.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      -- Optional: history tracking
      "ravitemer/codecompanion-history.nvim",
    },
    opts = {
      -- Adapter configuration for Mistral
      adapters = {
        http = {
          extend = {
            mistral = function()
              return {
                name = "codestral",
                schema = {
                  choices = {
                    "mistral-large-latest",
                    "magistral-medium-latest",
                    "codestral-latest",
                    "devstral-small-latest",
                    "devstral-medium-latest",
                  },
                  model = {
                    default = "devstral-medium-latest",
                  },
                },
              }
            end,
          },
        },
      },
      -- Inline completion configuration
      -- Note: inline is now configured under interactions
      interactions = {
        inline = {
          adapter = "mistral",
          keymaps = {
            accept_change = {
              modes = { n = "gA" },
              index = 1,
              callback = "keymaps.accept_change",
              description = "Accept change",
            },
            reject_change = {
              modes = { n = "gR" },
              index = 2,
              callback = "keymaps.reject_change",
              description = "Reject change",
            },
          },
        },
        chat = {
          adapter = "mistral",
        },
        cmd = {
          adapter = "mistral",
        },
      },
      -- Display configuration
      display = {
        chat = {
          welcome_message = {
            enabled = true,
          },
        },
      },
    },
    keys = {
      {
        "<leader>aq",
        ":CodeCompanion ",
        desc = "CodeCompanion actions",
        mode = { "n", "v" },
      },
      {
        "<leader>ao",
        ":CodeCompanionChat mistral<CR>",
        desc = "Chat with Mistral",
        mode = { "n", "v" },
      },
      {
        "<leader>am",
        ":CodeCompanionChat mistral<CR>",
        desc = "Chat with Mistral (alternative)",
        mode = { "n", "v" },
      },
    },
  })

  -- Minuet AI for local AI completions (Ollama)
  table.insert(M, {
    "milanglacier/minuet-ai.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "folke/snacks.nvim",
    },
    config = function()
      local minuet = require("minuet")
      
      -- Add toggle for Minuet AI completion
      Snacks.toggle({
        id = "minuet",
        name = "AI completion",
        get = function()
          return minuet.config["blink"].enable_auto_complete
        end,
        set = function(enabled)
          minuet.config["blink"].enable_auto_complete = enabled
        end,
      }):map("<leader>uk")

      minuet.setup({
        n_completions = 1,
        presets = {
          ollama = {
            throttle = 400,
            provider = "openai_fim_compatible",
            n_completions = 1,
            provider_options = {
              openai_fim_compatible = {
                api_key = "TERM",
                name = "Ollama",
                end_point = "http://localhost:11434/v1/completions",
                model = "qwen2.5-coder:7b",
                -- Alternative models:
                -- model = "codestral",
                -- model = "stable-code:latest",
                optional = {
                  max_tokens = 56,
                  top_p = 0.9,
                },
              },
            },
          },
        },
      })
      -- Disable auto-complete by default (can be toggled with <leader>uk)
      minuet.config["blink"].enable_auto_complete = false
    end,
  })
end

-- Blink.cmp configuration
-- This integrates with LazyVim's built-in blink.cmp support
-- and adds CodeCompanion and Minuet as AI completion sources
if no_weak_machine then
  table.insert(M, {
    "saghen/blink.cmp",
    dependencies = {
      "olimorris/codecompanion.nvim",
      "milanglacier/minuet-ai.nvim",
    },
    init = function()
      -- Add toggle for Blink completion
      local snacks = require("snacks")
      snacks
        .toggle({
          id = "blink_completion",
          name = "Blink completion",
          get = function()
            if vim.b.completion == nil then
              vim.b.completion = true
            end
            return vim.b.completion
          end,
          set = function(enabled)
            vim.b.completion = enabled
          end,
        })
        :map("<leader>uu")
    end,
    opts = {
      keymap = {
        -- Trigger Minuet completion with Alt+y
        ["<A-y>"] = {
          function(cmp)
            cmp.show({ providers = { "minuet" } })
          end,
        },
      },
      sources = {
        -- Default providers to use
        -- CodeCompanion is automatically added via its blink integration
        default = { "codecompanion", "minuet", "lsp", "path", "snippets", "buffer" },
        providers = {
          -- CodeCompanion blink provider (built-in to codecompanion.nvim)
          codecompanion = {
            name = "CodeCompanion",
            module = "codecompanion.providers.completion.blink",
            score_offset = 10,
            enabled = true,
          },
          -- Minuet blink provider
          minuet = {
            name = "minuet",
            module = "minuet.blink",
            score_offset = 8,
            enabled = true,
          },
        },
      },
      completion = {
        -- Don't prefetch on insert to avoid performance issues
        trigger = { prefetch_on_insert = false },
        -- Enable ghost text for AI completions
        ghost_text = {
          enabled = vim.g.ai_cmp,
        },
      },
    },
  })
end

-- Check for .no_ai file to disable all AI features
local home = os.getenv("PWD")
local f = io.open(home .. "/.no_ai", "r")
if f ~= nil then
  io.close(f)
  vim.notify("AI features disabled (found .no_ai file)")
  return {}
else
  return M
end
