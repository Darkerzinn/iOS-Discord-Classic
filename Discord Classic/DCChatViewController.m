//
//  DCChatViewController.m
//  Discord Classic
//
//  Created by Julian Triveri on 3/6/18.
//  Copyright (c) 2018 Julian Triveri. All rights reserved.
//

#import "DCChatViewController.h"
#import "DCServerCommunicator.h"
#import "TRMalleableFrameView.h"
#import "DCMessage.h"
#import "DCTools.h"
#import "DCChatTableCell.h"
#import "DCUser.h"
#import "DCImageViewController.h"
#import "TRMalleableFrameView.h"
#import "DCChatVideoAttachment.h"
#import "NSString+Emojize.h"
#import "QuickLook/QuickLook.h"
#import "DCCInfoViewController.h"
@interface DCChatViewController()
@property int numberOfMessagesLoaded;
@property UIImage* selectedImage;
@property UIRefreshControl *refreshControl;
@property BOOL isSendingMessage;
@property BOOL isLoadingMessages;
@property NSUInteger messageLoadGeneration;
@property BOOL hasPendingMessageLoad;
@property int pendingMessageLoadCount;
@property DCMessage *pendingMessageBefore;
@property DCChannel *pendingMessageChannel;
@property NSUInteger pendingMessageGeneration;
- (BOOL)isNotificationForSelectedChannel:(NSNotification *)notification;
@end

@implementation DCChatViewController

int lastTimeInterval = 0; // for typing indicator

static dispatch_queue_t chat_messages_queue;
- (dispatch_queue_t)get_chat_messages_queue {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        chat_messages_queue = dispatch_queue_create([@"Discord::API::Chat::Messages" UTF8String], DISPATCH_QUEUE_SERIAL);
    });
    return chat_messages_queue;
}

-(void)viewWillAppear:(BOOL)animated{
    [super viewWillAppear:animated];
    [[UIApplication sharedApplication] setStatusBarHidden:NO];
}

- (void)loadView {
	CGRect bounds = [UIScreen mainScreen].bounds;
	UIColor *chatBackground = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	UIView *root = [[UIView alloc] initWithFrame:bounds];
	root.backgroundColor = chatBackground;

	CGFloat composerHeight = 54.0;
	UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0.0, 0.0, bounds.size.width, bounds.size.height - composerHeight) style:UITableViewStylePlain];
	table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	table.backgroundColor = chatBackground;
	table.separatorStyle = UITableViewCellSeparatorStyleNone;
	table.indicatorStyle = UIScrollViewIndicatorStyleWhite;
	table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
	table.dataSource = self;
	table.delegate = self;
	[ root addSubview:table ];
	self.chatTableView = table;

	UIToolbar *composer = [[UIToolbar alloc] initWithFrame:CGRectMake(0.0, bounds.size.height - composerHeight, bounds.size.width, composerHeight)];
	composer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
	composer.barStyle = UIBarStyleBlack;
	composer.translucent = NO;
	composer.barTintColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
	[ root addSubview:composer ];
	self.toolbar = composer;

	UIButton *attach = [UIButton buttonWithType:UIButtonTypeSystem];
	attach.frame = CGRectMake(8.0, 8.0, 36.0, 38.0);
	[attach setTitle:@"＋" forState:UIControlStateNormal];
	attach.titleLabel.font = [UIFont systemFontOfSize:26.0 weight:UIFontWeightRegular];
	[attach addTarget:self action:@selector(chooseImage:) forControlEvents:UIControlEventTouchUpInside];
	[composer addSubview:attach];

	UIButton *send = [UIButton buttonWithType:UIButtonTypeSystem];
	send.frame = CGRectMake(bounds.size.width - 55.0, 8.0, 48.0, 38.0);
	send.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
	[send setTitle:@"Enviar" forState:UIControlStateNormal];
	send.titleLabel.font = [UIFont boldSystemFontOfSize:13.0];
	[send addTarget:self action:@selector(sendMessage:) forControlEvents:UIControlEventTouchUpInside];
	[composer addSubview:send];

	UITextView *input = [[UITextView alloc] initWithFrame:CGRectMake(49.0, 7.0, MAX(80.0, bounds.size.width - 110.0), 40.0)];
	input.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	input.font = [UIFont systemFontOfSize:15.0];
	input.backgroundColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
	input.textColor = [UIColor colorWithWhite:0.96 alpha:1.0];
	input.keyboardAppearance = UIKeyboardAppearanceDark;
	input.layer.cornerRadius = 8.0;
	input.layer.borderColor = [UIColor colorWithWhite:0.30 alpha:1.0].CGColor;
	input.layer.borderWidth = 1.0;
	input.clipsToBounds = YES;
	[composer addSubview:input];
	self.inputField = input;

	UILabel *placeholder = [[UILabel alloc] initWithFrame:CGRectMake(8.0, 0.0, input.bounds.size.width - 16.0, input.bounds.size.height)];
	placeholder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	placeholder.textColor = [UIColor colorWithWhite:0.62 alpha:1.0];
	placeholder.font = [UIFont systemFontOfSize:14.0];
	placeholder.userInteractionEnabled = NO;
	[ input addSubview:placeholder ];
	self.inputFieldPlaceholder = placeholder;

	UIImageView *shadow = [[UIImageView alloc] initWithFrame:CGRectZero];
	shadow.hidden = YES;
	self.insetShadow = shadow;
	self.view = root;
}

- (void)viewDidLoad{
	[super viewDidLoad];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleMessageCreate:) name:@"MESSAGE CREATE" object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleMessageDelete:) name:@"MESSAGE DELETE" object:nil];
    
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleMessageEdit:) name:@"MESSAGE EDIT" object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleAsyncReload) name:@"RELOAD CHAT DATA" object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"READY" object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
	
	    UIColor *chatBackground = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	    UIColor *composerBackground = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
	    UIColor *accentColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
	    self.view.backgroundColor = chatBackground;
	    self.chatTableView.backgroundColor = chatBackground;
	    self.chatTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	    self.chatTableView.indicatorStyle = UIScrollViewIndicatorStyleWhite;
	    self.toolbar.barTintColor = composerBackground;
	    self.toolbar.tintColor = accentColor;
	    self.toolbar.translucent = NO;
	    [self.toolbar setBackgroundImage:nil forToolbarPosition:UIToolbarPositionAny barMetrics:UIBarMetricsDefault];
	    self.inputField.backgroundColor = composerBackground;
	    self.inputField.textColor = [UIColor colorWithWhite:0.96 alpha:1.0];
	    self.inputField.font = [UIFont systemFontOfSize:15.0];
	    self.inputField.keyboardAppearance = UIKeyboardAppearanceDark;
	    self.inputField.layer.cornerRadius = 8.0f;
	    self.inputField.layer.borderColor = [UIColor colorWithWhite:0.30 alpha:1.0].CGColor;
	    self.inputField.layer.borderWidth = 1.0f;
	    self.inputField.clipsToBounds = YES;
	    self.inputFieldPlaceholder.textColor = [UIColor colorWithWhite:0.62 alpha:1.0];
	    self.insetShadow.hidden = YES;
	    [self.chatTableView registerClass:DCChatTableCell.class forCellReuseIdentifier:@"Grouped Message Cell"];
	    [self.chatTableView registerClass:DCChatTableCell.class forCellReuseIdentifier:@"Message Cell"];
	    [self.chatTableView registerClass:DCChatTableCell.class forCellReuseIdentifier:@"Reply Message Cell"];

		lastTimeInterval = 0;

	[self.inputField setDelegate:self];
	self.inputFieldPlaceholder.text = [NSString stringWithFormat:@"Mensagem %@", self.navigationItem.title];
		self.inputFieldPlaceholder.hidden = NO;
		self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Membros"
																						 style:UIBarButtonItemStylePlain
																						 target:self
																						 action:@selector(openMembers)];
	if (VERSION_MIN(@"6.0") && !self.refreshControl) {
		self.refreshControl = UIRefreshControl.new;
		self.refreshControl.attributedTitle = [[NSAttributedString alloc] initWithString:@"Mensagens anteriores"];
		[self.chatTableView addSubview:self.refreshControl];
		[self.refreshControl addTarget:self action:@selector(get50MoreMessages:) forControlEvents:UIControlEventValueChanged];
	}
    
}

- (BOOL) textViewShouldBeginEditing:(UITextView *)textView {
    self.inputFieldPlaceholder.hidden = self.inputField.text.length != 0;
    lastTimeInterval = 0;
    return YES;
}

-(void) textViewDidChange:(UITextView *)textView {
    self.inputFieldPlaceholder.hidden = self.inputField.text.length != 0;
    int currentTimeInterval = [[NSDate date] timeIntervalSince1970];
    if (currentTimeInterval - lastTimeInterval >= 10) {
        [DCServerCommunicator.sharedInstance.selectedChannel sendTypingIndicator];
        lastTimeInterval = currentTimeInterval;
    }
}

-(void) textViewDidEndEditing:(UITextView *)textView {
    self.inputFieldPlaceholder.hidden = self.inputField.text.length != 0;
    lastTimeInterval = 0;
}

- (void) handleAsyncReload {
    dispatch_async(dispatch_get_main_queue(), ^{
        //NSLog(@"async reload!");
        [self.chatTableView reloadData];
    });
}

- (BOOL)isNotificationForSelectedChannel:(NSNotification *)notification {
	id channelId = notification.userInfo[@"channel_id"];
	NSString *selectedChannelId = DCServerCommunicator.sharedInstance.selectedChannel.snowflake;
		if (![channelId isKindOfClass:NSString.class] || selectedChannelId.length == 0) return NO;
		return [channelId isEqualToString:selectedChannelId];
	}

- (void)handleReady {
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{ [self handleReady]; });
		return;
	}

	self.messageLoadGeneration += 1;
	self.hasPendingMessageLoad = NO;
	self.pendingMessageBefore = nil;
	self.pendingMessageChannel = nil;
	if (DCServerCommunicator.sharedInstance.selectedChannel) {
		self.messages = NSMutableArray.new;
		[self getMessages:50 beforeMessage:nil];
	} else if (VERSION_MIN(@"6.0") && self.refreshControl) {
		[self.refreshControl endRefreshing];
	}
}


- (void)handleMessageCreate:(NSNotification*)notification {
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{ [self handleMessageCreate:notification]; });
		return;
	}
	if (![self isNotificationForSelectedChannel:notification]) return;
	if (!self.messages) self.messages = NSMutableArray.new;
    //dispatch_async(dispatch_get_main_queue(), ^{
    DCMessage* newMessage = [DCTools convertJsonMessage:notification.userInfo];
	if (newMessage.snowflake.length == 0 || !newMessage.timestamp) return;
	for (DCMessage *existingMessage in self.messages)
		if ([existingMessage.snowflake isEqualToString:newMessage.snowflake]) return;
	
    if (self.messages.count > 0) {
        DCMessage* prevMessage = [self.messages objectAtIndex:self.messages.count - 1];
        if (prevMessage != nil && prevMessage.timestamp && newMessage.timestamp && prevMessage.author.snowflake.length > 0) {
            NSDateComponents* curComponents = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:newMessage.timestamp];
            NSDateComponents* prevComponents = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:prevMessage.timestamp];
            
            if ([prevMessage.author.snowflake isEqualToString:newMessage.author.snowflake]
                && ([newMessage.timestamp timeIntervalSince1970] - [prevMessage.timestamp timeIntervalSince1970] < 420)
                && curComponents.day == prevComponents.day
                && curComponents.month == prevComponents.month
                && curComponents.year == prevComponents.year) {
                newMessage.isGrouped = newMessage.referencedMessage == nil;
                
                if (newMessage.isGrouped ) {
                    float contentWidth = UIScreen.mainScreen.bounds.size.width - 63;
                    CGSize authorNameSize = [newMessage.author.globalName sizeWithFont:[UIFont boldSystemFontOfSize:15] constrainedToSize:CGSizeMake(contentWidth, MAXFLOAT) lineBreakMode:UILineBreakModeWordWrap];
                    
                    newMessage.contentHeight -= authorNameSize.height + 4;
                }
            }
        }
    }
    
        [self.messages addObject:newMessage];
        [self.chatTableView reloadData];
    //});
	
	if(self.viewingPresentTime)
		[self.chatTableView setContentOffset:CGPointMake(0, self.chatTableView.contentSize.height - self.chatTableView.frame.size.height) animated:NO];
}

- (void)handleMessageEdit:(NSNotification*)notification {
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{ [self handleMessageEdit:notification]; });
		return;
	}
	if (![self isNotificationForSelectedChannel:notification]) return;
	if (self.messages.count == 0) return;
	DCMessage *compareMessage = DCMessage.new;
	compareMessage.snowflake = [notification.userInfo valueForKey:@"id"];
	NSUInteger messageIndex = [self.messages indexOfObject:compareMessage];
	if (messageIndex == NSNotFound) return;
	compareMessage = [self.messages objectAtIndex:messageIndex];
	DCMessage* newMessage = [DCTools convertJsonMessage:notification.userInfo];
	if (!newMessage) return;
    
    // fix any potential missing fields from a partial response
    if (newMessage.author == nil || (id)newMessage.author == [NSNull null]) {
        newMessage.author = compareMessage.author;
        newMessage.contentHeight += compareMessage.contentHeight; // assume it's an embed update
    }
    if (newMessage.content == nil || (id)newMessage.content == [NSNull null])
        newMessage.content = compareMessage.content;
    if ((newMessage.attachments == nil || (id)newMessage.attachments == [NSNull null]) && newMessage.attachmentCount > 0)
        newMessage.attachments = compareMessage.attachments;
		newMessage.timestamp = compareMessage.timestamp;
		if (newMessage.editedTimestamp == nil || (id)newMessage.editedTimestamp == [NSNull null]) {
			newMessage.editedTimestamp = compareMessage.editedTimestamp;
		}
		newMessage.prettyTimestamp = compareMessage.prettyTimestamp;
	newMessage.referencedMessage = compareMessage.referencedMessage;

	if (messageIndex > 0) {
		DCMessage* prevMessage = [self.messages objectAtIndex:messageIndex-1];
		if (prevMessage != nil && newMessage.timestamp && prevMessage.timestamp) {
			NSDateComponents* curComponents = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:newMessage.timestamp];
            NSDateComponents* prevComponents = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:prevMessage.timestamp];
            
            if ([prevMessage.author.snowflake isEqualToString:newMessage.author.snowflake]
                && ([newMessage.timestamp timeIntervalSince1970] - [prevMessage.timestamp timeIntervalSince1970] < 420)
                && curComponents.day == prevComponents.day
                && curComponents.month == prevComponents.month
                && curComponents.year == prevComponents.year) {
                newMessage.isGrouped = newMessage.referencedMessage == nil;
                
                if (newMessage.isGrouped ) {
                    float contentWidth = UIScreen.mainScreen.bounds.size.width - 63;
                    CGSize authorNameSize = [newMessage.author.globalName sizeWithFont:[UIFont boldSystemFontOfSize:15] constrainedToSize:CGSizeMake(contentWidth, MAXFLOAT) lineBreakMode:UILineBreakModeWordWrap];
                    
                    newMessage.contentHeight -= authorNameSize.height + 4;
                }
            }
        }
    }
    
    //[self.messages addObject:newMessage];
    
	[self.messages replaceObjectAtIndex:messageIndex withObject:newMessage];
    
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.chatTableView reloadData];
    });
    
}

- (void)handleMessageDelete:(NSNotification*)notification {
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{ [self handleMessageDelete:notification]; });
		return;
	}
	if (![self isNotificationForSelectedChannel:notification]) return;
	if (self.messages.count == 0) return;
	DCMessage *compareMessage = DCMessage.new;
	compareMessage.snowflake = [notification.userInfo valueForKey:@"id"];
	NSUInteger deletedIndex = [self.messages indexOfObject:compareMessage];
	if (deletedIndex == NSNotFound) return;
	NSUInteger index = deletedIndex + 1;

	if (index < self.messages.count) {
		DCMessage* newMessage = [self.messages objectAtIndex:index];

		if (newMessage != nil) {
			DCMessage* prevMessage = (deletedIndex > 0) ? [self.messages objectAtIndex:deletedIndex-1] : nil;
			if (prevMessage != nil && newMessage.timestamp && prevMessage.timestamp) {
                NSDateComponents* curComponents = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:newMessage.timestamp];
                NSDateComponents* prevComponents = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:prevMessage.timestamp];
                
                if (newMessage.timestamp && prevMessage.timestamp && prevMessage.author.snowflake.length > 0 && [prevMessage.author.snowflake isEqualToString:newMessage.author.snowflake]
                    && ([newMessage.timestamp timeIntervalSince1970] - [prevMessage.timestamp timeIntervalSince1970] < 420)
                    && curComponents.day == prevComponents.day
                    && curComponents.month == prevComponents.month
                    && curComponents.year == prevComponents.year) {
                    Boolean oldGroupedFlag = newMessage.isGrouped;
                    newMessage.isGrouped = newMessage.referencedMessage == nil;
                    
                    if (newMessage.isGrouped && (newMessage.isGrouped != oldGroupedFlag)) {
                        float contentWidth = UIScreen.mainScreen.bounds.size.width - 63;
                        CGSize authorNameSize = [newMessage.author.globalName sizeWithFont:[UIFont boldSystemFontOfSize:15] constrainedToSize:CGSizeMake(contentWidth, MAXFLOAT) lineBreakMode:UILineBreakModeWordWrap];
                        
                        newMessage.contentHeight -= authorNameSize.height + 4;
                    }
				} else if (newMessage.isGrouped) {
					newMessage.isGrouped = false;
					float contentWidth = UIScreen.mainScreen.bounds.size.width - 63;
					CGSize authorNameSize = [newMessage.author.globalName sizeWithFont:[UIFont boldSystemFontOfSize:15] constrainedToSize:CGSizeMake(contentWidth, MAXFLOAT) lineBreakMode:UILineBreakModeWordWrap];
					newMessage.contentHeight += authorNameSize.height + 4;
				}
			} else if (newMessage.isGrouped) {
				newMessage.isGrouped = NO;
				float contentWidth = UIScreen.mainScreen.bounds.size.width - 63;
				CGSize authorNameSize = [newMessage.author.globalName sizeWithFont:[UIFont boldSystemFontOfSize:15] constrainedToSize:CGSizeMake(contentWidth, MAXFLOAT) lineBreakMode:UILineBreakModeWordWrap];
				newMessage.contentHeight += authorNameSize.height + 4;
			}
		}
    }
    
	[self.messages removeObject:compareMessage];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.chatTableView reloadData];
    });
				
}


- (void)getMessages:(int)numberOfMessages beforeMessage:(DCMessage*)message{
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{ [self getMessages:numberOfMessages beforeMessage:message]; });
		return;
	}
	DCChannel *channel = DCServerCommunicator.sharedInstance.selectedChannel;
	if (!channel) {
		if (self.refreshControl) [self.refreshControl endRefreshing];
		return;
	}
	if (self.isLoadingMessages) {
		self.hasPendingMessageLoad = YES;
		self.pendingMessageLoadCount = numberOfMessages;
		self.pendingMessageBefore = message;
		self.pendingMessageChannel = channel;
		self.pendingMessageGeneration = self.messageLoadGeneration;
		return;
	}
	self.isLoadingMessages = YES;
	NSUInteger requestGeneration = self.messageLoadGeneration;
	dispatch_async([self get_chat_messages_queue], ^{
		NSArray *newMessages = [channel getMessages:numberOfMessages beforeMessage:message];
		dispatch_async(dispatch_get_main_queue(), ^{
			self.isLoadingMessages = NO;
			BOOL requestIsCurrent = requestGeneration == self.messageLoadGeneration && DCServerCommunicator.sharedInstance.selectedChannel == channel;
			if (requestIsCurrent) {
				if (!self.messages) self.messages = NSMutableArray.new;
				NSMutableSet *knownIds = NSMutableSet.new;
				for (DCMessage *existing in self.messages)
					if (existing.snowflake.length) [knownIds addObject:existing.snowflake];
				NSMutableArray *uniqueMessages = NSMutableArray.new;
				for (DCMessage *candidate in newMessages) {
					if (candidate.snowflake.length && [knownIds containsObject:candidate.snowflake]) continue;
					if (candidate.snowflake.length) [knownIds addObject:candidate.snowflake];
					[uniqueMessages addObject:candidate];
				}
				if (uniqueMessages.count > 0) {
					NSIndexSet *indexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, uniqueMessages.count)];
					[self.messages insertObjects:uniqueMessages atIndexes:indexes];
					if (self.isViewLoaded && self.chatTableView) {
						[self.chatTableView reloadData];
						CGFloat scrollOffset = -self.chatTableView.height;
						for (DCMessage *newMessage in uniqueMessages)
							scrollOffset += newMessage.contentHeight + (newMessage.attachmentCount * 224) + (newMessage.attachmentCount > 0 ? 11 : 0);
						[self.chatTableView setContentOffset:CGPointMake(0, scrollOffset) animated:NO];
					}
				}
			}
			if (self.hasPendingMessageLoad) {
				int pendingCount = self.pendingMessageLoadCount;
				DCMessage *pendingBefore = self.pendingMessageBefore;
				DCChannel *pendingChannel = self.pendingMessageChannel;
				NSUInteger pendingGeneration = self.pendingMessageGeneration;
				self.hasPendingMessageLoad = NO;
				self.pendingMessageBefore = nil;
				self.pendingMessageChannel = nil;
				if (pendingGeneration == self.messageLoadGeneration && pendingChannel == DCServerCommunicator.sharedInstance.selectedChannel) {
					[self getMessages:pendingCount beforeMessage:pendingBefore];
					return;
				}
			}
			if (VERSION_MIN(@"6.0") && self.refreshControl) [self.refreshControl endRefreshing];
		});
	});
}


- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath{
	//static NSString *guildCellIdentifier = @"Channel Cell";
	
	DCChatTableCell* cell;
	
		DCMessage* messageAtRowIndex = [self.messages objectAtIndex:indexPath.row];
    
    if (messageAtRowIndex.isGrouped)
        cell = [tableView dequeueReusableCellWithIdentifier:@"Grouped Message Cell"];
    else if (messageAtRowIndex.referencedMessage != nil)
        cell = [tableView dequeueReusableCellWithIdentifier:@"Reply Message Cell"];
	    else
	        cell = [tableView dequeueReusableCellWithIdentifier:@"Message Cell"];

	    cell.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	    cell.contentView.backgroundColor = [UIColor clearColor];
	    cell.selectionStyle = UITableViewCellSelectionStyleNone;
	    cell.contentTextView.backgroundColor = [UIColor clearColor];
	    cell.contentTextView.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
	    cell.contentTextView.font = [UIFont systemFontOfSize:14.0];
	    cell.authorLabel.textColor = [UIColor colorWithWhite:1.0 alpha:1.0];
	    cell.timestampLabel.textColor = [UIColor colorWithWhite:0.58 alpha:1.0];
	    cell.referencedAuthorLabel.textColor = [UIColor colorWithRed:0.72 green:0.74 blue:0.80 alpha:1.0];
	    cell.referencedMessage.textColor = [UIColor colorWithWhite:0.68 alpha:1.0];
    
    if (messageAtRowIndex.referencedMessage != nil) {
        [cell.referencedAuthorLabel setText:messageAtRowIndex.referencedMessage.author.globalName];
        [cell.referencedMessage setText:messageAtRowIndex.referencedMessage.content];
        [cell.referencedMessage setFrame:CGRectMake(messageAtRowIndex.referencedMessage.authorNameWidth, cell.referencedMessage.y, self.chatTableView.width-messageAtRowIndex.authorNameWidth, cell.referencedMessage.height)];
        
        [cell.referencedProfileImage setImage:messageAtRowIndex.referencedMessage.author.profileImage];
        cell.referencedProfileImage.layer.cornerRadius = cell.referencedProfileImage.frame.size.height / 2;
        cell.referencedProfileImage.layer.masksToBounds = YES;
    }
    
    if (!messageAtRowIndex.isGrouped) {
        [cell.authorLabel setText:messageAtRowIndex.author.globalName];
        [cell.timestampLabel setText:messageAtRowIndex.prettyTimestamp];
        [cell.timestampLabel setFrame:CGRectMake(messageAtRowIndex.authorNameWidth, cell.timestampLabel.y, self.chatTableView.width-messageAtRowIndex.authorNameWidth, cell.timestampLabel.height)];
    }
	
    NSString* content = [messageAtRowIndex.content emojizedString];
    
    content = [content stringByReplacingOccurrencesOfString:@"\u2122\uFE0F" withString:@"™"];
    content = [content stringByReplacingOccurrencesOfString:@"\u00AE\uFE0F" withString:@"®"];
    
	if (messageAtRowIndex.editedTimestamp != nil) {
		content = [content stringByAppendingString:@" (editada)"];
    }
    
	[cell.contentTextView setText:content];
	
	[cell.contentTextView setHeight:[cell.contentTextView sizeThatFits:CGSizeMake(cell.contentTextView.width, MAXFLOAT)].height];
	
    if (!messageAtRowIndex.isGrouped) {
        if(messageAtRowIndex.author.avatarDecoration && [messageAtRowIndex.author.avatarDecoration class] == [UIImage class]) {
            [cell.avatarDecoration setImage:messageAtRowIndex.author.avatarDecoration];
            cell.avatarDecoration.layer.hidden = NO;
            cell.avatarDecoration.opaque = NO;
        } else {
            cell.avatarDecoration.layer.hidden = YES;
        }
        [cell.profileImage setImage:messageAtRowIndex.author.profileImage];
        cell.profileImage.layer.cornerRadius = cell.profileImage.frame.size.height / 2;
        cell.profileImage.layer.masksToBounds = YES;
    }
	
    
	[cell.contentView setBackgroundColor:messageAtRowIndex.pingingUser ? [UIColor colorWithRed:48.0/255.0 green:55.0/255.0 blue:91.0/255.0 alpha:1.0] : [UIColor clearColor]];
    
    cell.contentView.layer.cornerRadius = 4;
    cell.contentView.layer.masksToBounds = YES;
	
	for (UIView *subView in cell.subviews) {
		if ([subView isKindOfClass:[UIImageView class]]) {
			[subView removeFromSuperview];
		}
        if ([subView isKindOfClass:[DCChatVideoAttachment class]]) {
			[subView removeFromSuperview];
		}
        if ([subView isKindOfClass:[QLPreviewController class]]) {
			[subView removeFromSuperview];
		}
	}
	//dispatch_async(dispatch_get_main_queue(), ^{
	int imageViewOffset = cell.contentTextView.height + (messageAtRowIndex.isGrouped ? 12 : 36);
	
	for(id attachment in messageAtRowIndex.attachments){
        if([attachment isKindOfClass:[UIImage class]]) {
            UIImageView* imageView = UIImageView.new;
            UIImage* image = attachment;
            CGFloat aspectRatio = image.size.width / image.size.height;
            int newWidth = 200 * aspectRatio;
            int newHeight = 200;
            if (newWidth > self.chatTableView.width - 66) {
                newWidth = self.chatTableView.width - 66;
                newHeight = newWidth / aspectRatio;
            }
            [imageView setFrame:CGRectMake(55, imageViewOffset, newWidth, newHeight)];
            [imageView setImage:attachment];
            imageViewOffset += 210;
            
            [imageView setContentMode: UIViewContentModeScaleAspectFit];
            
            UITapGestureRecognizer *singleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tappedImage:)];
            singleTap.numberOfTapsRequired = 1;
            imageView.userInteractionEnabled = YES;
            
            [imageView addGestureRecognizer:singleTap];
            
            imageView.layer.cornerRadius = 6;
            imageView.layer.masksToBounds = YES;
            
            [cell addSubview:imageView];
        } else if ([attachment isKindOfClass:[DCChatVideoAttachment class]]) {
            NSLog(@"add video!");
            DCChatVideoAttachment *video = attachment;
            
            UITapGestureRecognizer *singleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tappedVideo:)];
            singleTap.numberOfTapsRequired = 1;
            [video.playButton addGestureRecognizer:singleTap];
            video.playButton.userInteractionEnabled = YES;
            
            CGFloat aspectRatio = video.thumbnail.image.size.width / video.thumbnail.image.size.height;
            int newWidth = 200 * aspectRatio;
            int newHeight = 200;
            if (newWidth > self.chatTableView.width - 66) {
                newWidth = self.chatTableView.width - 66;
                newHeight = newWidth / aspectRatio;
            }
            [video setFrame:CGRectMake(55, imageViewOffset, newWidth, newHeight)];
            
            imageViewOffset += 210;
            
            [cell addSubview:video];
        } else if ([attachment isKindOfClass:[QLPreviewController class]]) {
            NSLog(@"Add QuickLook!");
            QLPreviewController *preview = attachment;
            
            /*UITapGestureRecognizer *singleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tappedVideo:)];
            singleTap.numberOfTapsRequired = 1;
            [video.playButton addGestureRecognizer:singleTap];
            video.playButton.userInteractionEnabled = YES;
            
            CGFloat aspectRatio = video.thumbnail.image.size.width / video.thumbnail.image.size.height;
            int newWidth = 200 * aspectRatio;
            int newHeight = 200;
            if (newWidth > self.chatTableView.width - 66) {
                newWidth = self.chatTableView.width - 66;
                newHeight = newWidth / aspectRatio;
            }
            [video setFrame:CGRectMake(55, imageViewOffset, newWidth, newHeight)];*/
            
            imageViewOffset += 210;
            
            [cell addSubview:preview.view];
        }
        
	}
    //});
	return cell;
}


- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath{
	DCMessage* messageAtRowIndex = [self.messages objectAtIndex:indexPath.row];
    
	return messageAtRowIndex.contentHeight + (messageAtRowIndex.attachmentCount * 224) + (messageAtRowIndex.attachmentCount > 0 ? 11 : 0);
}


- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath{
	self.selectedMessage = self.messages[indexPath.row];
	
	if([self.selectedMessage.author.snowflake isEqualToString: DCServerCommunicator.sharedInstance.snowflake]){
		UIActionSheet *messageActionSheet = [[UIActionSheet alloc] initWithTitle:self.selectedMessage.content delegate:self cancelButtonTitle:@"Cancelar" destructiveButtonTitle:@"Excluir" otherButtonTitles:nil];
		[messageActionSheet setTag:1];
		[messageActionSheet setDelegate:self];
		[messageActionSheet showInView:self.view];
	}
}


- (void)actionSheet:(UIActionSheet *)popup clickedButtonAtIndex:(NSInteger)buttonIndex {
	if ([popup tag] == 1) {
        if(buttonIndex == 0)
            [self.selectedMessage deleteMessage];
    } else if ([popup tag] == 2) { // Image Source selection
        UIImagePickerController *picker = UIImagePickerController.new;
        // TODO: add video send function
        picker.mediaTypes = [UIImagePickerController availableMediaTypesForSourceType:
                             UIImagePickerControllerSourceTypeCamera];
        //picker.videoQuality = UIImagePickerControllerQualityTypeLow;
        picker.delegate = (id)self;
        
        if (buttonIndex == 0) {
            if ([UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
                picker.sourceType = UIImagePickerControllerSourceTypeCamera;
            } else {
                NSLog(@"Camera not available on this device.");
                return;
            }
        } else if (buttonIndex == 1) {
            picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        } else {
            // Cancel tapped or another option (safe to ignore)
            return;
        }
        [picker viewWillAppear:YES];
        [self presentViewController:picker animated:YES completion:nil];
        [picker viewWillAppear:YES];
    }
}


- (void)scrollViewDidScroll:(UIScrollView *)scrollView{
	self.viewingPresentTime = (scrollView.contentOffset.y >= scrollView.contentSize.height - scrollView.height - 10);
}

-(NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return 1;}

-(NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return self.messages.count;}


- (void)keyboardWillShow:(NSNotification *)notification {
	
	//thx to Pierre Legrain
	//http://pyl.io/2015/08/17/animating-in-sync-with-ios-keyboard/
	
	int keyboardHeight = [[notification.userInfo objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].size.height;
	float keyboardAnimationDuration = [[notification.userInfo objectForKey:UIKeyboardAnimationDurationUserInfoKey] floatValue];
	int keyboardAnimationCurve = [[notification.userInfo objectForKey: UIKeyboardAnimationCurveUserInfoKey] integerValue];
	
	[UIView beginAnimations:nil context:NULL];
	[UIView setAnimationDuration:keyboardAnimationDuration];
	[UIView setAnimationCurve:keyboardAnimationCurve];
	[UIView setAnimationBeginsFromCurrentState:YES];
	[self.chatTableView setHeight:self.view.height - keyboardHeight - self.toolbar.height];
	[self.toolbar setY:self.view.height - keyboardHeight - self.toolbar.height];
	[UIView commitAnimations];
	
	
	if(self.viewingPresentTime)
		[self.chatTableView setContentOffset:CGPointMake(0, self.chatTableView.contentSize.height - self.chatTableView.frame.size.height) animated:NO];
}


- (void)keyboardWillHide:(NSNotification *)notification {
	
	float keyboardAnimationDuration = [[notification.userInfo objectForKey:UIKeyboardAnimationDurationUserInfoKey] floatValue];
	int keyboardAnimationCurve = [[notification.userInfo objectForKey: UIKeyboardAnimationCurveUserInfoKey] integerValue];
	
	[UIView beginAnimations:nil context:NULL];
	[UIView setAnimationDuration:keyboardAnimationDuration];
	[UIView setAnimationCurve:keyboardAnimationCurve];
	[UIView setAnimationBeginsFromCurrentState:YES];
	[self.chatTableView setHeight:self.view.height - self.toolbar.height];
	[self.toolbar setY:self.view.height - self.toolbar.height];
	[UIView commitAnimations];
}

- (IBAction)sendMessage:(id)sender {
	NSString *message = self.inputField.text ?: @"";
	if ([message stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length == 0) {
		[self.inputField resignFirstResponder];
		return;
	}
	if (self.isSendingMessage) return;
	DCChannel *channel = DCServerCommunicator.sharedInstance.selectedChannel;
	if (!channel) {
		UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Nenhum canal selecionado" message:@"Volte à lista de canais e abra uma conversa antes de enviar." delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
		[alert show];
		return;
		}
		self.isSendingMessage = YES;
		if ([sender respondsToSelector:@selector(setEnabled:)]) [(id)sender setEnabled:NO];
		__weak typeof(self) weakSelf = self;
		__weak id weakSender = sender;
		[channel sendMessage:message completion:^(BOOL success, NSString *errorMessage) {
			DCChatViewController *strongSelf = weakSelf;
			if (!strongSelf) return;
			strongSelf.isSendingMessage = NO;
			if ([weakSender respondsToSelector:@selector(setEnabled:)]) [(id)weakSender setEnabled:YES];
			if (!success) {
				UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Falha ao enviar" message:errorMessage ?: @"Confira sua conexão e tente novamente." delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
				[alert show];
				return;
			}
			if ([strongSelf.inputField.text isEqualToString:message]) strongSelf.inputField.text = @"";
			strongSelf.inputFieldPlaceholder.hidden = strongSelf.inputField.text.length > 0;
			lastTimeInterval = 0;
			if (strongSelf.viewingPresentTime)
				[strongSelf.chatTableView setContentOffset:CGPointMake(0, strongSelf.chatTableView.contentSize.height - strongSelf.chatTableView.frame.size.height) animated:YES];
		}];
}

- (void)tappedImage:(UITapGestureRecognizer *)sender {
	[self.inputField resignFirstResponder];
	self.selectedImage = ((UIImageView*)sender.view).image;
	if (!self.selectedImage) return;
	DCImageViewController *imageViewer = [[DCImageViewController alloc] init];
	imageViewer.imageToShow = self.selectedImage;
	[self.navigationController pushViewController:imageViewer animated:YES];
}

- (void)openMembers {
	[self.inputField resignFirstResponder];
	DCCInfoViewController *members = [[DCCInfoViewController alloc] init];
	[self.navigationController pushViewController:members animated:YES];
}

-(void)tappedVideo:(UITapGestureRecognizer *)sender {
    [self.inputField resignFirstResponder];
    NSLog(@"Tapped video!");
    dispatch_async(dispatch_get_main_queue(), ^{
        MPMoviePlayerViewController *player;
        @try {
            NSURL *url = ((DCChatVideoAttachment*)((UIImageView*)sender.view).superview).videoURL;
            player = [[MPMoviePlayerViewController alloc] initWithContentURL: url];
        } @catch (id exception) {
            NSLog(@"Silly movie error %@", exception);
        }
	        if (!player) return;
	        player.moviePlayer.repeatMode = MPMovieRepeatModeOne;
        UIWindow *backgroundWindow = [[UIApplication sharedApplication] keyWindow];
        [player.view setFrame:backgroundWindow.frame];
        //[self.view addSubview:player.moviePlayer.view];
        [self presentMoviePlayerViewControllerAnimated: player];
        [player.moviePlayer play];
    });
}

-(void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender{
	if ([segue.identifier isEqualToString:@"Chat to Gallery"]){
		
		DCImageViewController	*imageViewController = [segue destinationViewController];
		
		if ([imageViewController isKindOfClass:DCImageViewController.class]){
			dispatch_async(dispatch_get_main_queue(), ^{
				[imageViewController.imageView setImage:self.selectedImage];
			});
		}
	}
    if ([segue.identifier isEqualToString:@"Chat to Right Sidebar"]){
		DCCInfoViewController *rightSidebar = [segue destinationViewController];
		
		if ([rightSidebar isKindOfClass:DCCInfoViewController.class]){
			
			DCServerCommunicator.sharedInstance.selectedChannel = [DCServerCommunicator.sharedInstance.channels valueForKey:@"422135452657647622"];
			
			[rightSidebar.navigationItem setTitle:@"Channel Name"]; //toru idk how to do this
			
		}
	}
}


- (IBAction)chooseImage:(id)sender {
	[self.inputField resignFirstResponder];
    
    if([UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
        
        UIActionSheet *imageSourceActionSheet = [[UIActionSheet alloc] initWithTitle:nil
                                                                            delegate:self
                                                                   cancelButtonTitle:@"Cancelar"
                                                              destructiveButtonTitle:nil
                                                                   otherButtonTitles:@"Tirar foto ou vídeo", @"Escolher existente", nil];
        [imageSourceActionSheet setTag:2]; // Assign a unique tag for this actionsheet
        [imageSourceActionSheet showInView:self.view];
    } else {
        // camera is not supported!
        UIImagePickerController *picker = UIImagePickerController.new;
        
        //picker.mediaTypes = [UIImagePickerController availableMediaTypesForSourceType: UIImagePickerControllerSourceTypeCamera];
        
        picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        
        [picker setDelegate:self];
        
        [picker viewWillAppear:YES];
        [self presentViewController:picker animated:YES completion:nil];
        [picker viewWillAppear:YES];
    }
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    [picker dismissModalViewControllerAnimated:YES];
    
    NSString *mediaType = [info objectForKey:UIImagePickerControllerMediaType];
    
    if ([mediaType isEqualToString:@"public.movie"]) { // Check if it's a video
        NSURL *videoURL = [info objectForKey:UIImagePickerControllerMediaURL];
        NSString *extension = [videoURL pathExtension];
        
        NSString *mimeType;
        if ([extension caseInsensitiveCompare:@"mov"] == NSOrderedSame) {
            mimeType = @"video/mov";
        } else if ([extension caseInsensitiveCompare:@"mp4"] == NSOrderedSame) {
            mimeType = @"video/mp4";
        } else {
            NSLog(@"Unsupported video format: %@", extension);
            return;
        }
        
        NSLog(@"MIME type %@", mimeType);
        
        // Use the sendVideo:mimeType: function to send the video
        [DCServerCommunicator.sharedInstance.selectedChannel sendVideo:videoURL mimeType:mimeType];
        
    } else if ([mediaType isEqualToString:@"public.image"]) { // Check if it's an image
        UIImage* originalImage = [info objectForKey:UIImagePickerControllerEditedImage];
        if (!originalImage) originalImage = [info objectForKey:UIImagePickerControllerOriginalImage];
        if (!originalImage) originalImage = [info objectForKey:UIImagePickerControllerCropRect];
        
        // Determine the MIME type for the image based on the data
        NSString *mimeType = @"image/jpeg";
        
        NSString *extension = [info[UIImagePickerControllerReferenceURL] pathExtension];
        if ([extension caseInsensitiveCompare:@"png"] == NSOrderedSame)
            mimeType = @"image/png";
        else if ([extension caseInsensitiveCompare:@"gif"] == NSOrderedSame)
            mimeType = @"image/gif";
        if ([mimeType isEqualToString:@"image/gif"]) {
            ALAssetsLibrary *library = [[ALAssetsLibrary alloc] init];
            [library assetForURL:[info objectForKey:UIImagePickerControllerReferenceURL]
                     resultBlock:^(ALAsset *asset) {
                         ALAssetRepresentation *representation = [asset defaultRepresentation];
                         
                         Byte *buffer = (Byte*)malloc((NSUInteger)representation.size);
                         NSUInteger buffered = [representation getBytes:buffer fromOffset:0 length:(NSUInteger)representation.size error:nil];
                         NSData *data = [NSData dataWithBytesNoCopy:buffer length: buffered freeWhenDone:YES];
                         
                         [DCServerCommunicator.sharedInstance.selectedChannel sendData:data mimeType:mimeType];
                         
                     }
                    failureBlock:^(NSError *error)
             {
                 NSLog(@"couldn't get asset: %@", error);
                 
             }
             ];
            
        } else {
            [DCServerCommunicator.sharedInstance.selectedChannel sendImage:originalImage mimeType:mimeType];
        }
    }
}

-(void)get50MoreMessages:(UIRefreshControl *)control {
	if (self.messages.count == 0) {
		[control endRefreshing];
		return;
	}
	//dispatch_queue_t apiQueue = dispatch_queue_create([[NSString stringWithFormat:@"Discord::API::Receive::getMessages%i", arc4random_uniform(4)] UTF8String], NULL);
    //dispatch_async(apiQueue, ^{
        [self getMessages:50 beforeMessage:[self.messages objectAtIndex:0]];
    //});
    //dispatch_release(apiQueue);
}
@end
