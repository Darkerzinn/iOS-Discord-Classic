//
//  DCInfoPageViewController.m
//  Discord Classic
//

#import "DCInfoPageViewController.h"

@implementation DCInfoPageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.title = @"Sobre";
    self.tableView.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    self.tableView.separatorColor = [UIColor colorWithWhite:0.22 alpha:1.0];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)section;
    return 3;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"AboutInformationCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
    NSArray *titles = @[@"Discord Classic", @"Mensagens e interface nativa", @"Código-fonte no GitHub"];
    NSArray *details = @[@"Versão 1.4 · iOS 9.3.5 · ARMv7", @"Sem chamadas de voz", @"Darkerzinn/iOS-Discord-Classic"];
    cell.textLabel.text = titles[indexPath.row];
    cell.detailTextLabel.text = details[indexPath.row];
    cell.textLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    cell.backgroundColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
    cell.contentView.backgroundColor = cell.backgroundColor;
    if (indexPath.row == 2) cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row == 2) {
        NSURL *url = [NSURL URLWithString:@"https://github.com/Darkerzinn/iOS-Discord-Classic"];
        if ([UIApplication.sharedApplication canOpenURL:url])
            [UIApplication.sharedApplication openURL:url];
    }
}

@end
