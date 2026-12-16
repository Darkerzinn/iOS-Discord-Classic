//
//  DCChatVideoAttachment.m
//  Discord Classic
//

#import "DCChatVideoAttachment.h"

@implementation DCChatVideoAttachment

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor = [UIColor colorWithRed:24.0/255.0 green:25.0/255.0 blue:28.0/255.0 alpha:1.0];
    self.clipsToBounds = YES;
    self.layer.cornerRadius = 6.0;

    UIImageView *thumbnail = [[UIImageView alloc] initWithFrame:CGRectZero];
    thumbnail.contentMode = UIViewContentModeScaleAspectFill;
    thumbnail.clipsToBounds = YES;
    thumbnail.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1.0];
    [self addSubview:thumbnail];
    self.thumbnail = thumbnail;

    UIImageView *play = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"Video-play-button"]];
    play.contentMode = UIViewContentModeScaleAspectFit;
    play.userInteractionEnabled = YES;
    if (!play.image) {
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(44.0, 44.0), NO, 0.0);
        CGContextRef context = UIGraphicsGetCurrentContext();
        [[UIColor colorWithWhite:0 alpha:0.58] setFill];
        CGContextFillEllipseInRect(context, CGRectMake(0.0, 0.0, 44.0, 44.0));
        [[UIColor whiteColor] setFill];
        UIBezierPath *triangle = [UIBezierPath bezierPath];
        [triangle moveToPoint:CGPointMake(18.0, 12.0)];
        [triangle addLineToPoint:CGPointMake(18.0, 32.0)];
        [triangle addLineToPoint:CGPointMake(33.0, 22.0)];
        [triangle closePath];
        [triangle fill];
        play.image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    [self addSubview:play];
    self.playButton = play;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.thumbnail.frame = self.bounds;
    CGSize size = CGSizeMake(44.0, 44.0);
    self.playButton.frame = CGRectMake((self.bounds.size.width - size.width) / 2.0,
                                       (self.bounds.size.height - size.height) / 2.0,
                                       size.width,
                                       size.height);
}

@end
