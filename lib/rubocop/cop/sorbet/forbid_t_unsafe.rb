# frozen_string_literal: true

require "rubocop"

module RuboCop
  module Cop
    module Sorbet
      # Disallows using `T.unsafe` anywhere, as well as `T.let(foo, T.untyped)` and
      # `T.cast(foo, T.untyped)`, which are equivalent.
      #
      # `T.let(foo, T.untyped)` is allowed as the value of an instance variable, class variable, global
      # variable or constant assignment, because that is how Sorbet declares the type of those and
      # `T.unsafe` cannot do so.
      #
      # Set `AutocorrectToRBS: true` to replace supported calls with RBS inline comments.
      #
      # @example
      #
      #   # bad
      #   T.unsafe(foo)
      #   T.let(foo, T.untyped)
      #   T.cast(foo, T.untyped)
      #
      #   # good
      #   foo #: as untyped
      #
      #   # good, declares the type of the instance variable
      #   @foo = T.let(foo, T.untyped)
      class ForbidTUnsafe < RuboCop::Cop::Base
        include RBSAssertionCorrection
        extend AutoCorrector

        MSG = "Do not use `T.unsafe`."
        MSG_EQUIVALENT = "Do not use `T.%<method>s(..., T.untyped)`; it is equivalent to `T.unsafe`."
        RESTRICT_ON_SEND = [:unsafe, :let, :cast].freeze
        DECLARATION_TYPES = [:ivasgn, :cvasgn, :gvasgn, :casgn].freeze

        # @!method t_unsafe?(node)
        def_node_matcher(:t_unsafe?, "(send (const nil? :T) :unsafe _)")

        # @!method t_assertion_to_untyped?(node)
        def_node_matcher(
          :t_assertion_to_untyped?,
          "(send (const nil? :T) {:let :cast} _ (send (const nil? :T) :untyped))",
        )

        def on_send(node)
          if t_unsafe?(node)
            add_offense(node) { |corrector| autocorrect_untyped_to_rbs(corrector, node) }
          elsif t_assertion_to_untyped?(node) && !(node.method?(:let) && declaration?(node))
            message = format(MSG_EQUIVALENT, method: node.method_name)
            add_offense(node, message: message) { |corrector| autocorrect_untyped_to_rbs(corrector, node) }
          end
        end
        alias_method :on_csend, :on_send

        private

        def declaration?(node)
          parent = node.parent
          return false unless parent
          return false unless parent.children.last.equal?(node)

          parent = parent.children.first if parent.type?(:or_asgn, :and_asgn)
          parent.type?(*DECLARATION_TYPES)
        end

        def autocorrect_untyped_to_rbs(corrector, node)
          autocorrect_rbs_assertion(corrector, node, allow_assignment: true) do
            [node.first_argument.source, "as untyped"]
          end
        end
      end
    end
  end
end
