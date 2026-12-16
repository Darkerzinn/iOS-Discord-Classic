//
//  DCChatTableCell.m
//  Discord Classic
//

#import "DCChatTableCell.h"

@implementation DCChatTableCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (!self) return nil;

    self.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    self.contentView.backgroundColor = [UIColor clearColor];
    self.contentView.clipsToBounds = NO;
    self.selectionStyle = UITableViewCellSelectionStyleNone;

    self.avatarDecoration = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarDecoration.contentMode = UIViewContentModeScaleAspectFit;
    self.avatarDecoration.hidden = YES;
    [self.contentView addSubview:self.avatarDecoration];

    self.profileImage = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.profileImage.contentMode = UIViewContentModeScaleAspectFill;
    self.profileImage.clipsToBounds = YES;
    self.profileImage.layer.cornerRadius = 19.0;
    [self.contentView addSubview:self.profileImage];

    self.referencedProfileImage = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.referencedProfileImage.contentMode = UIViewContentModeScaleAspectFill;
    self.referencedProfileImage.clipsToBounds = YES;
    self.referencedProfileImage.layer.cornerRadius = 9.0;
    [self.contentView addSubview:self.referencedProfileImage];

    self.authorLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.authorLabel.font = [UIFont boldSystemFontOfSize:15.0];
    self.authorLabel.textColor = [UIColor whiteColor];
    self.authorLabel.numberOfLines = 0;
    [self.contentView addSubview:self.authorLabel];

    self.timestampLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.timestampLabel.font = [UIFont systemFontOfSize:10.0];
    self.timestampLabel.textColor = [UIColor colorWithWhite:0.58 alpha:1.0];
    [self.contentView addSubview:self.timestampLabel];

    self.referencedAuthorLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.referencedAuthorLabel.font = [UIFont boldSystemFontOfSize:11.0];
    self.referencedAuthorLabel.textColor = [UIColor colorWithRed:0.72 green:0.74 blue:0.80 alpha:1.0];
    [self.contentView addSubview:self.referencedAuthorLabel];

    self.referencedMessage = [[UILabel alloc] initWithFrame:CGRectZero];
    self.referencedMessage.font = [UIFont systemFontOfSize:11.0];
    self.referencedMessage.textColor = [UIColor colorWithWhite:0.68 alpha:1.0];
    self.referencedMessage.numberOfLines = 1;
    self.referencedMessage.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.contentView addSubview:self.referencedMessage];

    self.contentTextView = [[UITextView alloc] initWithFrame:CGRectZero];
    self.contentTextView.backgroundColor = [UIColor clearColor];
    self.contentTextView.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
    self.contentTextView.font = [UIFont systemFontOfSize:14.0];
    self.contentTextView.editable = NO;
    self.contentTextView.scrollEnabled = NO;
    self.contentTextView.textContainerInset = UIEdgeInsetsZero;
    self.contentTextView.textContainer.lineFragmentPadding = 0.0;
    self.contentTextView.dataDetectorTypes = UIDataDetectorTypeLink;
    [self.contentView addSubview:self.contentTextView];

    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.authorLabel.text = nil;
    self.timestampLabel.text = nil;
    self.profileImage.image = nil;
    self.avatarDecoration.image = nil;
    self.referencedProfileImage.image = nil;
    self.referencedAuthorLabel.text = nil;
    self.referencedMessage.text = nil;
    self.contentTextView.text = nil;
    self.avatarDecoration.hidden = YES;
    self.profileImage.hidden = NO;
    self.referencedProfileImage.hidden = YES;
    self.referencedAuthorLabel.hidden = YES;
    self.referencedMessage.hidden = YES;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    CGFloat rowHeight = self.contentView.bounds.size.height;
    BOOL grouped = [self.reuseIdentifier isEqualToString:@"Grouped Message Cell"];
    BOOL reply = [self.reuseIdentifier isEqualToString:@"Reply Message Cell"];
    CGFloat authorY = reply ? 21.0 : (grouped ? 0.0 : 7.0);
    CGFloat textY = reply ? 40.0 : (grouped ? 4.0 : 26.0);
    CGFloat avatarY = reply ? 24.0 : 7.0;

    self.profileImage.frame = CGRectMake(10.0, avatarY, 38.0, 38.0);
    self.avatarDecoration.frame = CGRectMake(4.0, avatarY - 6.0, 50.0, 50.0);
    self.authorLabel.frame = CGRectMake(60.0, authorY, MAX(0.0, width - 72.0), 19.0);
    self.timestampLabel.frame = CGRectMake(60.0, authorY + 1.0, MAX(0.0, width - 72.0), 16.0);

    self.referencedProfileImage.frame = CGRectMake(60.0, 1.0, 18.0, 18.0);
    self.referencedAuthorLabel.frame = CGRectMake(83.0, 1.0, MAX(0.0, width - 95.0), 16.0);
    self.referencedMessage.frame = CGRectMake(60.0, 17.0, MAX(0.0, width - 72.0), 18.0);
    CGRect contentFrame = self.contentTextView.frame;
    contentFrame.origin = CGPointMake(60.0, textY);
    contentFrame.size.width = MAX(0.0, width - 72.0);
    if (contentFrame.size.height <= 0.0)
        contentFrame.size.height = MAX(0.0, rowHeight - textY);
    self.contentTextView.frame = contentFrame;

    if (grouped) {
        self.authorLabel.hidden = YES;
        self.timestampLabel.hidden = YES;
        self.profileImage.hidden = YES;
        self.avatarDecoration.hidden = YES;
    } else {
        self.authorLabel.hidden = NO;
        self.timestampLabel.hidden = NO;
        self.profileImage.hidden = NO;
    }
    if (reply) {
        self.referencedProfileImage.hidden = NO;
        self.referencedAuthorLabel.hidden = NO;
        self.referencedMessage.hidden = NO;
    } else {
        self.referencedProfileImage.hidden = YES;
        self.referencedAuthorLabel.hidden = YES;
        self.referencedMessage.hidden = YES;
    }
}

@end
