require "big"

module Webb
  # Mirrors the subset of Go's flag.FlagSet semantics that rodney's command
  # argument parsers rely on: single/double dashes, `-flag=value`, boolean
  # flags not consuming the next argument, parsing stops at the first
  # non-flag argument or `--`, and Go's error strings.
  class GoFlagSet
    enum Kind
      Int
      Bool
      String
    end

    class IntHandle
      property value : Int64

      def initialize(@value : Int64)
      end
    end

    class BoolHandle
      property? value : Bool

      def initialize(@value : Bool)
      end
    end

    class StringHandle
      property value : String

      def initialize(@value : String)
      end
    end

    private class Flag
      getter kind : Kind
      getter int_handle : IntHandle?
      getter bool_handle : BoolHandle?
      getter string_handle : StringHandle?

      def initialize(@kind : Kind, @int_handle : IntHandle? = nil,
                     @bool_handle : BoolHandle? = nil, @string_handle : StringHandle? = nil)
      end
    end

    @flags = {} of String => Flag
    @visited = Set(String).new
    @args = [] of String

    def define_int(name : String, target : IntHandle) : Nil
      @flags[name] = Flag.new(Kind::Int, int_handle: target)
    end

    def define_bool(name : String, target : BoolHandle) : Nil
      @flags[name] = Flag.new(Kind::Bool, bool_handle: target)
    end

    def define_string(name : String, target : StringHandle) : Nil
      @flags[name] = Flag.new(Kind::String, string_handle: target)
    end

    def has_flag?(name : String) : Bool
      @flags.has_key?(name)
    end

    def visited?(name : String) : Bool
      @visited.includes?(name)
    end

    def narg : Int32
      @args.size
    end

    def arg(index : Int32) : String
      index >= 0 && index < @args.size ? @args[index] : ""
    end

    # Returns nil on success or the Go flag error string on failure.
    def parse(arguments : Array(String)) : String?
      @args = arguments.dup
      loop do
        seen, error = parse_one
        next if seen
        return error if error
        return
      end
    end

    private def pop_arg : String
      value = @args[0]
      @args = @args.size > 1 ? @args[1..] : [] of String
      value
    end

    # ameba:disable Metrics/CyclomaticComplexity
    private def parse_one : {Bool, String?}
      return {false, nil} if @args.empty?

      raw = @args[0]
      return {false, nil} if raw.size < 2 || raw[0] != '-'

      minuses = 1
      if raw[1] == '-'
        minuses = 2
        if raw.size == 2
          @args = @args.size > 1 ? @args[1..] : [] of String
          return {false, nil}
        end
      end

      name = raw[minuses..]
      if name.empty? || name[0] == '-' || name[0] == '='
        return {false, "bad flag syntax: #{raw}"}
      end

      @args = @args.size > 1 ? @args[1..] : [] of String
      has_value = false
      value = ""
      if equals = name.index('=')
        value = name[(equals + 1)..]
        has_value = true
        name = name[0...equals]
      end

      flag = @flags[name]?
      unless flag
        return {false, "flag: help requested"} if name == "help" || name == "h"
        return {false, "flag provided but not defined: -#{name}"}
      end

      if flag.kind == Kind::Bool
        target = flag.bool_handle
        return {false, "invalid boolean flag"} unless target
        if has_value
          parsed = GoFlagSet.parse_bool(value)
          if parsed.nil?
            return {false, "invalid boolean value #{value.inspect} for -#{name}: invalid syntax"}
          end
          target.value = parsed
        else
          target.value = true
        end
      else
        if !has_value && !@args.empty?
          value = pop_arg
          has_value = true
        end
        return {false, "flag needs an argument: -#{name}"} unless has_value

        case flag.kind
        when Kind::Int
          handle = flag.int_handle
          return {false, "invalid int flag"} unless handle
          parsed, reason = GoFlagSet.parse_int(value)
          if reason
            return {false, "invalid value #{value.inspect} for flag -#{name}: #{reason}"}
          end
          handle.value = parsed
        when Kind::String
          handle = flag.string_handle
          return {false, "invalid string flag"} unless handle
          handle.value = value
        end
      end

      @visited.add(name)
      {true, nil}
    end

    # Go's `findUnknownFlag(args, fs)` helper from rodney main.go.
    def self.find_unknown_flag(args : Array(String), flags : GoFlagSet) : String
      args.each do |arg|
        next unless arg.starts_with?("-")
        name = arg.lstrip('-')
        return arg unless flags.has_flag?(name)
      end
      args.first? || ""
    end

    def self.parse_bool(value : String) : Bool?
      case value
      when "1", "t", "T", "TRUE", "true", "True"
        true
      when "0", "f", "F", "FALSE", "false", "False"
        false
      else
        return
      end
    end

    # Go's flag intValue.Set uses strconv.ParseInt(s, 0, strconv.IntSize)
    # and reports only "parse error" or "value out of range".
    # ameba:disable Metrics/CyclomaticComplexity
    def self.parse_int(text : String) : {Int64, String?}
      return {0_i64, "parse error"} if text.empty?

      s = text
      negative = false
      if s.starts_with?('+') || s.starts_with?('-')
        negative = s.starts_with?('-')
        s = s[1..]
      end
      return {0_i64, "parse error"} if s.empty?

      base = 10
      underscores = false
      explicit_prefix = false
      if s.size >= 2 && s[0] == '0' && (s[1] == 'x' || s[1] == 'X')
        base = 16
        underscores = true
        explicit_prefix = true
        s = s[2..]
      elsif s.size >= 2 && s[0] == '0' && (s[1] == 'b' || s[1] == 'B')
        base = 2
        underscores = true
        explicit_prefix = true
        s = s[2..]
      elsif s.size >= 2 && s[0] == '0' && (s[1] == 'o' || s[1] == 'O')
        base = 8
        underscores = true
        explicit_prefix = true
        s = s[2..]
      elsif s[0] == '0'
        base = 8
        underscores = true
      end
      return {0_i64, "parse error"} if s.empty?

      if explicit_prefix && s[0] == '_'
        s = s[1..]
        return {0_i64, "parse error"} if s.empty?
      end

      value = BigInt.new(0)
      digits = 0
      previous_digit = false
      i = 0
      while i < s.size
        ch = s[i]
        if ch == '_'
          unless underscores && previous_digit && i + 1 < s.size && digit_value(s[i + 1], base)
            return {0_i64, "parse error"}
          end
          i += 1
          next
        end
        digit = digit_value(ch, base)
        return {0_i64, "parse error"} unless digit
        value = value * base + digit
        digits += 1
        previous_digit = true
        i += 1
      end
      return {0_i64, "parse error"} if digits == 0

      value = -value if negative
      if value < BigInt.new(Int64::MIN) || value > BigInt.new(Int64::MAX)
        return {0_i64, "value out of range"}
      end
      {value.to_i64, nil}
    end

    def self.digit_value(char : Char, base : Int32) : Int32?
      digit = if char >= '0' && char <= '9'
                char.ord - '0'.ord
              elsif char >= 'a' && char <= 'f'
                char.ord - 'a'.ord + 10
              elsif char >= 'A' && char <= 'F'
                char.ord - 'A'.ord + 10
              else
                return
              end
      digit < base ? digit : nil
    end
  end
end
