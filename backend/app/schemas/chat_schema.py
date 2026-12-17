"""Khai báo cấu trúc dữ liệu, kiểm tra đầu vào và tuần tự hóa cho tư vấn với dược sĩ."""
from marshmallow import Schema, fields, validate, validates_schema, ValidationError


class ChatQuerySchema(Schema):
    """Schema ChatQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ."""
    before = fields.Integer(load_default=None, allow_none=True, validate=validate.Range(min=1, max=9223372036854775807))


class ChatQueueSchema(Schema):
    """Schema ChatQueueSchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ."""
    search = fields.String(load_default='', validate=validate.Length(max=100))
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))


class ChatUnitSchema(Schema):
    """Schema ChatUnitSchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ."""
    MaThuoc = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))
    MaDonGia = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))
    SoLuong = fields.Integer(load_default=1, strict=True, validate=validate.Range(min=1, max=2147483647))


class ChatSendSchema(Schema):
    """Schema ChatSendSchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ."""
    request_id = fields.UUID(required=True)
    kind = fields.String(required=True, validate=validate.OneOf(['text', 'image', 'product', 'offer']))
    text = fields.String(validate=validate.Length(min=1, max=4000))
    url = fields.String(validate=validate.Length(min=1, max=2000))
    items = fields.List(fields.Nested(ChatUnitSchema), validate=validate.Length(min=1, max=30))

    @validates_schema
    def content(self, data, **kwargs):
        """Kiểm tra và chuẩn hóa nội dung tin nhắn."""
        fields_set = set(data) - {'kind', 'request_id'}
        if data['kind'] == 'product':
            if fields_set not in ({'items'}, {'items', 'text'}):
                raise ValidationError('Invalid message content.')
        else:
            expected = {'text': {'text'}, 'image': {'url'}, 'offer': {'items'}}[data['kind']]
            if fields_set != expected:
                raise ValidationError('Invalid message content.')
        if 'text' in data and (not data['text'].strip() or '\0' in data['text']):
            raise ValidationError('Invalid text.')
        if 'items' in data and (len({line['MaDonGia'] for line in data['items']}) != len(data['items'])
                               or (data['kind'] == 'product' and len(data['items']) != 1)):
            raise ValidationError('Invalid products.')


class ChatReadSchema(Schema):
    """Schema ChatReadSchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ."""
    last_id = fields.String(required=True, validate=validate.Regexp(r'^[1-9][0-9]{0,18}$'))


class AiChatSchema(Schema):
    """Schema AiChatSchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ."""
    request_id = fields.UUID(load_default=None, allow_none=True)
    text = fields.String(required=True, validate=validate.Length(min=1, max=2000))

    @validates_schema
    def content(self, data, **kwargs):
        """Kiểm tra và chuẩn hóa nội dung tin nhắn."""
        if not data['text'].strip() or '\0' in data['text']:
            raise ValidationError('Invalid text.')
