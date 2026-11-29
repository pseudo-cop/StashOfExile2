import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/item_parser/domain/item_parse_exception.dart';
import 'package:poe_core/src/features/item_parser/domain/item_text_parser.dart';

/// Turns a captured item text into a [ParsedItem].
class ParseItemText {
  /// Creates the use case.
  const new([this._parser = const ItemTextParser()]);

  final ItemTextParser _parser;

  /// Parses [itemText].
  ///
  /// Throws an [ItemParseException] when the text is not an item copy.
  ParsedItem call(String itemText) => _parser.parse(itemText);
}
