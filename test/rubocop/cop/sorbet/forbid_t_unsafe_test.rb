# frozen_string_literal: true

require "test_helper"

module RuboCop
  module Cop
    module Sorbet
      class ForbidTUnsafeTest < ::Minitest::Test
        MSG = "Do not use `T.unsafe`."
        T_LET_MSG = "Do not use `T.let(..., T.untyped)`; it is equivalent to `T.unsafe`."
        T_CAST_MSG = "Do not use `T.cast(..., T.untyped)`; it is equivalent to `T.unsafe`."

        def test_adds_offense_when_using_t_let_with_t_untyped
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => false))

          assert_offense(<<~RUBY)
            T.let(foo, T.untyped)
            ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}

            x = T.let(foo, T.untyped)
                ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}

            consume(T.let(foo, T.untyped))
                    ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}

            @foo = wrap(T.let(foo, T.untyped))
                        ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}
          RUBY

          assert_no_corrections
        end

        def test_adds_offense_when_using_t_cast_with_t_untyped
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => false))

          assert_offense(<<~RUBY)
            T.cast(foo, T.untyped)
            ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}

            x = T.cast(foo, T.untyped)
                ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}

            consume(T.cast(foo, T.untyped))
                    ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}

            @foo = T.cast(foo, T.untyped)
                   ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}
          RUBY

          assert_no_corrections
        end

        def test_does_not_add_offense_when_t_cast_uses_a_type_other_than_t_untyped
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_no_offenses(<<~RUBY)
            T.cast(foo, Integer)
            T.cast(foo, T.nilable(Integer))
            T.cast(foo, T::Array[T.untyped])
          RUBY
        end

        def test_autocorrects_t_cast_with_t_untyped_to_an_rbs_untyped_assertion_when_enabled
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            T.cast(foo, T.untyped)
            ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}

            x = T.cast(foo, T.untyped)
                ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}

            consume(T.cast(foo, T.untyped))
                    ^^^^^^^^^^^^^^^^^^^^^^ #{T_CAST_MSG}
          RUBY

          assert_correction(<<~RUBY)
            foo #: as untyped

            x = foo #: as untyped

            consume(
              foo #: as untyped
            )
          RUBY
        end

        def test_adds_offense_when_t_let_is_the_only_expression_in_the_file
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            T.let(foo, T.untyped)
            ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}
          RUBY

          assert_correction(<<~RUBY)
            foo #: as untyped
          RUBY
        end

        def test_does_not_add_offense_when_t_let_uses_a_type_other_than_t_untyped
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_no_offenses(<<~RUBY)
            T.let(foo, Integer)
            T.let(foo, T.nilable(Integer))
            T.let(foo, T::Array[T.untyped])
          RUBY
        end

        def test_does_not_add_offense_when_t_let_declares_a_variable_or_constant
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_no_offenses(<<~RUBY)
            @foo = T.let(foo, T.untyped)
            @@foo = T.let(foo, T.untyped)
            $foo = T.let(foo, T.untyped)
            FOO = T.let(foo, T.untyped)
            Foo::BAR = T.let(foo, T.untyped)
            @foo ||= T.let(foo, T.untyped)
            @foo &&= T.let(foo, T.untyped)
            FOO ||= T.let(foo, T.untyped)
          RUBY
        end

        def test_autocorrects_t_let_with_t_untyped_to_an_rbs_untyped_assertion_when_enabled
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            T.let(foo, T.untyped)
            ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}

            x = T.let(foo, T.untyped)
                ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}

            T.let(foo, T.untyped) # some comment
            ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}

            consume(T.let(foo, T.untyped))
                    ^^^^^^^^^^^^^^^^^^^^^ #{T_LET_MSG}
          RUBY

          assert_correction(<<~RUBY)
            foo #: as untyped

            x = foo #: as untyped

            foo #: as untyped # some comment

            consume(
              foo #: as untyped
            )
          RUBY
        end

        def test_adds_offense_when_using_t_unsafe
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => false))

          assert_offense(<<~RUBY)
            T.unsafe(foo)
            ^^^^^^^^^^^^^ #{MSG}

            x = T.unsafe(foo)
                ^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_no_corrections
        end

        def test_autocorrects_t_unsafe_to_an_rbs_untyped_assertion_when_enabled
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            # café
            T.unsafe(foo)
            ^^^^^^^^^^^^^ #{MSG}

            x = T.unsafe(foo)
                ^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_correction(<<~RUBY)
            # café
            foo #: as untyped

            x = foo #: as untyped
          RUBY
        end

        def test_autocorrection_preserves_a_trailing_comment
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            T.unsafe(foo) # some comment
            ^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_correction(<<~RUBY)
            foo #: as untyped # some comment
          RUBY
        end

        def test_autocorrects_t_unsafe_used_as_an_argument
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            consume(T.unsafe(foo))
                    ^^^^^^^^^^^^^ #{MSG}
            consume(first, T.unsafe(foo), last)
                           ^^^^^^^^^^^^^ #{MSG}
            consume(value: T.unsafe(foo))
                           ^^^^^^^^^^^^^ #{MSG}
            consume(first, T.unsafe("already #: marker"), last)
                           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_correction(<<~RUBY)
            consume(
              foo #: as untyped
            )
            consume(
              first,
              foo, #: as untyped
              last
            )
            consume(
              value: foo #: as untyped
            )
            consume(
              first,
              "already #: marker", #: as untyped
              last
            )
          RUBY
        end

        def test_autocorrects_positional_and_keyword_splats
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            consume(*T.unsafe(values))
                     ^^^^^^^^^^^^^^^^ #{MSG}
            consume(**T.unsafe(options))
                      ^^^^^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_correction(<<~RUBY)
            consume(
              *(
                values #: as untyped
              )
            )
            consume(
              **(
                options #: as untyped
              )
            )
          RUBY
        end

        def test_does_not_autocorrect_a_keyword_splat_of_an_implicit_hash
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            consume(**T.unsafe(required: value, **options))
                      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_no_corrections
        end

        def test_does_not_autocorrect_inside_a_single_line_block
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            assert_raises { consume(T.unsafe(foo)) }
                                    ^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_no_corrections
        end

        def test_does_not_autocorrect_t_unsafe_with_an_existing_rbs_annotation
          @cop = target_cop.new(cop_config("AutocorrectToRBS" => true))

          assert_offense(<<~RUBY)
            T.unsafe(foo) #: as Existing
            ^^^^^^^^^^^^^ #{MSG}
          RUBY

          assert_no_corrections
        end

        private

        def target_cop
          ForbidTUnsafe
        end
      end
    end
  end
end
